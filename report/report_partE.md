# 14. Part E – Manipulating the Query Optimizer

## 14.1 Objective

The objective of Part E is to observe which join algorithm the PostgreSQL query optimizer selects for an equi-join, and how the plan, estimated cost and actual execution time change when the selected algorithm is disabled with the `SET` command.

### Query

```sql
SELECT *
FROM cup_matches, played_in
WHERE cup_matches.mid = played_in.mid;
```

### Environment

- PostgreSQL 19 with pgAdmin, on a single machine for both datasets.
- Small dataset: `cup_db` (2,680 matches, 58,960 players).
- Large dataset: `cup_db_big` (15,000,000 matches, 150,000,000 players).
- Only the primary keys exist (`cup_matches_pkey` on `mid`, `played_in_pkey` on `(mid, name)`). No additional indexes were created.
- `EXPLAIN ANALYZE` was used for every question on both datasets, so every plan reports the estimated cost and the actual execution time.

### Commands Used

| Question | Small dataset | Large dataset |
|---|---|---|
| E.Q1 | Default settings | Default settings |
| E.Q2 | `SET enable_hashjoin = off;` | `SET enable_hashjoin = off;` |
| E.Q3 | `SET enable_nestloop = off;` | `SET enable_mergejoin = off;` |

E.Q3 disables the algorithm chosen in E.Q2. Because the optimizer chose a different algorithm in E.Q2 for each dataset, the second `SET` command is different for the Small and Large datasets.

## 14.2 Small Dataset

### E.Q1 – Default Plan

PostgreSQL selected a **Hash Join**. The smaller table `cup_matches` was scanned and loaded into an in-memory hash table, then `played_in` was scanned once and each row was probed against the hash table.

- Join Algorithm: Hash Join.
- Estimated Cost: 1201.91.
- Execution Time: 11.751 ms.
- Buffers: 397 shared hits.
- Hash table: 1 batch, 192 kB of memory.

### E.Q2 – Hash Join Disabled

PostgreSQL switched to a **Nested Loop** join. For each row of `played_in`, the matching match was fetched through an Index Scan on `cup_matches_pkey`. A Memoize node cached the results for the 2,680 distinct `mid` values, giving a 95.45% cache hit rate (56,280 hits, 2,680 misses).

- Join Algorithm: Nested Loop with Memoize.
- Estimated Cost: 3242.47.
- Execution Time: 25.534 ms.
- Buffers: 5,757 shared hits.

### E.Q3 – Hash Join and Nested Loop Disabled

PostgreSQL switched to a **Merge Join**. Both tables were read in `mid` order through their primary-key indexes, so no explicit Sort step was needed.

- Join Algorithm: Merge Join.
- Estimated Cost: 4391.89.
- Execution Time: 26.806 ms.
- Buffers: 59,280 shared hits.

### Results Comparison

| Metric | E.Q1 | E.Q2 | E.Q3 |
|---|---:|---:|---:|
| Join Algorithm | Hash Join | Nested Loop + Memoize | Merge Join |
| Estimated Cost | 1201.91 | 3242.47 | 4391.89 |
| Execution Time | 11.751 ms | 25.534 ms | 26.806 ms |
| Shared Buffers | 397 | 5,757 | 59,280 |

### Discussion

On the Small dataset, the optimizer's choice was correct. The Hash Join had the lowest estimated cost and also the lowest execution time.

The hash table for 2,680 matches fitted in memory in a single batch, so each table was read only once with a sequential scan (397 buffers in total).

The Nested Loop was more expensive because it performed one index lookup per `played_in` row. Memoize reduced the real index lookups to 2,680, but the per-row overhead still doubled the execution time.

The Merge Join had the highest cost. Its `played_in` input came from an Index Scan on `played_in_pkey`, which visits the table in index order and touched 59,250 buffers, about 150 times more than the sequential scan in E.Q1.

The order of estimated costs (Hash < Nested Loop < Merge) matches the order of actual execution times, which shows that the cost model is accurate when the data fits in memory.

## 14.3 Large Dataset

### E.Q1 – Default Plan

PostgreSQL again selected a **Hash Join**, building the hash table on `cup_matches` (15 million rows) and probing it with `played_in` (150 million rows).

The hash table did not fit in the available working memory (`work_mem`), so PostgreSQL split it into **256 batches** and wrote them to temporary files on disk (892,001 temporary blocks written and read again). The plan ran in a single process without parallel workers.

- Join Algorithm: Hash Join (256 batches, single process).
- Estimated Cost: 5,263,198.00.
- Execution Time: 262,612 ms (262.6 s).

### E.Q2 – Hash Join Disabled

PostgreSQL switched to a **parallel Merge Join** under a Gather node with 2 workers (3 processes in total). Since neither input is read in `mid` order by a sequential scan, both tables had to be sorted first. Both sorts used an external merge on disk (about 1.6 GB per process for `played_in` and 572 MB per process for `cup_matches`).

- Join Algorithm: Merge Join (parallel, Gather with 2 workers, external sorts).
- Estimated Cost: 32,280,925.51.
- Execution Time: 229,411 ms (229.4 s).

### E.Q3 – Hash Join and Merge Join Disabled

PostgreSQL switched to a **parallel Nested Loop** under a Gather node with 2 workers. `cup_matches` was read with a Parallel Seq Scan, and for each of the 15 million matches the 10 matching players were fetched through an Index Scan on `played_in_pkey`.

- Join Algorithm: Nested Loop (parallel, Gather with 2 workers, Index Scan on `played_in_pkey`).
- Estimated Cost: 127,556,028.58.
- Execution Time: 328,618 ms (328.6 s).
- Buffers: 208,237,445 shared hits and 1,876,194 reads (about 99% of the pages were already in memory).

### Results Comparison

| Metric | E.Q1 | E.Q2 | E.Q3 |
|---|---:|---:|---:|
| Join Algorithm | Hash Join | Merge Join | Nested Loop |
| Parallel Workers | None | 2 | 2 |
| Estimated Cost | 5,263,198.00 | 32,280,925.51 | 127,556,028.58 |
| Execution Time | 262.6 s | **229.4 s** | 328.6 s |
| Rank by Time | 2nd | **1st (fastest)** | 3rd (slowest) |

### Discussion

On the Large dataset, **the plan picked by the optimizer was not the fastest one**.

The Hash Join had by far the lowest estimated cost, about 6 times lower than the Merge Join. However, the Merge Join finished 33.2 seconds earlier (about 13% faster).

Two reasons explain this difference:

1. **Hash table spilled to disk.** The 15 million `cup_matches` rows did not fit in `work_mem`, so the Hash Join was split into 256 batches. Both tables were partly written to temporary files and read back, which added a large amount of disk I/O.
2. **No parallelism in the Hash Join.** E.Q1 ran in a single process, while the Merge Join in E.Q2 divided the scanning, sorting and joining work across 3 processes. The work done in parallel reduced the elapsed time even though the total work (and the estimated cost) was much higher.

The estimated cost is an abstract measure of the total work, based on default parameters such as `seq_page_cost`, `random_page_cost` and `cpu_tuple_cost`. It is not a prediction of elapsed time on a specific machine. On a modern machine with fast storage and enough memory, the external sorts of the Merge Join were cheaper in practice than the cost model assumed.

The Nested Loop was the slowest because it performed 15 million index lookups into `played_in_pkey`. Even with about 99% of the pages found in memory, the 208 million buffer accesses made it the most expensive plan both in estimated cost and in execution time.

## 14.4 Comparison Between Small and Large Datasets

| Metric | Small Dataset | Large Dataset |
|---|---|---|
| Optimizer's default choice (E.Q1) | Hash Join | Hash Join |
| Choice after disabling Hash Join (E.Q2) | Nested Loop + Memoize | Merge Join (parallel) |
| Choice after the second SET (E.Q3) | Merge Join | Nested Loop (parallel) |
| Fastest plan | Hash Join | Merge Join |
| Optimizer's choice was the fastest? | Yes | No |

- With the Small dataset, everything fitted in memory, and the order of the estimated costs matched the order of the actual times.
- With the Large dataset, the hash table spilled to disk and parallel execution changed the picture, so the cheapest estimated plan was not the fastest.
- The second-best algorithm also changed with data size: Nested Loop with Memoize was preferred on the Small dataset (few distinct `mid` values, high cache hit rate), while Merge Join was preferred on the Large dataset.

---

# Additions to "Overall Results Comparison"

## Part E – Join Algorithms

| Dataset | Hash Join (E.Q1) | Second Plan (E.Q2) | Third Plan (E.Q3) | Optimizer's Pick | Fastest |
|---|---:|---:|---:|---|---|
| Small | 1201.91 / 11.8 ms | 3242.47 / 25.5 ms (Nested Loop) | 4391.89 / 26.8 ms (Merge Join) | Hash Join | Hash Join |
| Large | 5,263,198.00 / 262.6 s | 32,280,925.51 / 229.4 s (Merge Join) | 127,556,028.58 / 328.6 s (Nested Loop) | Hash Join | Merge Join |

**Observation:**

The optimizer chose the Hash Join on both datasets because it had the lowest estimated cost. On the Small dataset it was also the fastest plan. On the Large dataset, the hash table spilled to disk in 256 batches and ran in a single process, so the parallel Merge Join finished about 13% faster despite an estimated cost about 6 times higher.

# Additions to "Final Conclusion"

In Part E, disabling join algorithms with the `SET enable_*` commands showed how a DBA can influence the query optimizer. For the Small dataset, the default Hash Join was the best plan and there was no reason to override it. For the Large dataset, the optimizer still chose the Hash Join, but forcing a parallel Merge Join with `SET enable_hashjoin = off;` reduced the execution time from 262.6 s to 229.4 s. The estimated cost measures the total work, not the elapsed time, so the cheapest plan is not always the fastest when memory runs out or when other plans can run in parallel. A better long-term fix than disabling join algorithms would be to increase `work_mem` or tune the cost parameters to the hardware, and then compare the plans again.
