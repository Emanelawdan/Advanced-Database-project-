# 12. Part C – Indexing the Rating Column

## 12.1 Objective

The objective of Part C is to analyze whether an index on the `rating` column is used when the query condition applies an arithmetic expression to that column (`rating*3`).

### Query

```sql
SELECT *
FROM cup_matches
WHERE rating * 3 > 20;
```

### Index Creation

```sql
CREATE INDEX idx_cup_matches_rating ON cup_matches(rating);
```

## 12.2 Small Dataset

### Before Index Creation

PostgreSQL used a Sequential Scan and evaluated the condition `rating * 3 > 20` as a filter on every row.

- Execution Plan: Sequential Scan (Seq Scan).
- Estimated Cost: 61.20.
- Actual Rows Returned: 901.
- Execution Time: 0.567 ms.

### After Index Creation

PostgreSQL continued using a Sequential Scan. The index on `rating` was not used.

- Execution Plan: Sequential Scan (Seq Scan).
- Estimated Cost: 61.20.
- Actual Rows Returned: 901.
- Execution Time: 0.354 ms.

### Results Comparison

| Metric | Before Index | After Index |
|---|---:|---:|
| Execution Plan | Seq Scan | Seq Scan |
| Estimated Cost | 61.20 | 61.20 |
| Actual Rows | 901 | 901 |
| Execution Time | 0.567 ms | 0.354 ms |

### Discussion

The index did not change the execution plan or the estimated cost.

The estimated cost can be calculated directly: 21 pages × 1.0 + 2,680 rows × 0.01 + 2,680 rows × 2 operators × 0.0025 = 21 + 26.8 + 13.4 = **61.20**. Each row is evaluated with two operators: the multiplication and the comparison.

A B-tree index on `rating` stores the values of `rating` in sorted order. PostgreSQL can use it only for a condition of the form `rating <operator> constant`, where the column appears alone. In this query the column is inside the expression `rating * 3`, and PostgreSQL does not rewrite `rating * 3 > 20` as `rating > 6.67`. Therefore, the index cannot be used.

This was verified in three ways:

- With `SET enable_seqscan = off`, PostgreSQL still produced the same Seq Scan, marked `Disabled: true`. No index path was available.
- When the condition was rewritten as `rating > 20/3.0`, PostgreSQL used a Bitmap Index Scan on `idx_cup_matches_rating`, with an estimated cost of 51.26.
- An expression index, `CREATE INDEX ON cup_matches((rating*3))`, matches the original condition. PostgreSQL then chose a Bitmap Index Scan, with an estimated cost of 53.48.

The execution time difference is small and is related to caching, not to the index.

## 12.3 Large Dataset

### Before Index Creation

PostgreSQL used a Sequential Scan on the `cup_matches` table.

- Execution Plan: Sequential Scan (Seq Scan).
- Estimated Cost: 338,638.26.
- Actual Rows Returned: 5,049,506.
- Execution Time: 8,875.087 ms.

### After Index Creation

PostgreSQL continued using a Sequential Scan. The index on `rating` was not used.

- Execution Plan: Sequential Scan (Seq Scan).
- Estimated Cost: 338,638.26.
- Actual Rows Returned: 5,049,506.
- Execution Time: 8,970.683 ms.

### Results Comparison

| Metric | Before Index | After Index |
|---|---:|---:|
| Execution Plan | Seq Scan | Seq Scan |
| Estimated Cost | 338,638.26 | 338,638.26 |
| Actual Rows | 5,049,506 | 5,049,506 |
| Execution Time | 8,875.087 ms | 8,970.683 ms |

### Discussion

The index did not change the execution plan or estimated cost, for the same reason as in the Small dataset: the index on `rating` cannot serve a condition on `rating * 3`. The cost follows the same formula: 113,637 pages + 15,000,084 × 0.01 + 15,000,084 × 2 × 0.0025 = **338,638.26**.

The Large dataset also shows the effect of selectivity. About 33.7% of the table (5 million rows) satisfies the condition. Even when the index was made usable, PostgreSQL still preferred the Seq Scan:

| Variant | Chosen Plan | Estimated Cost | Forced Index Plan Cost |
|---|---|---:|---:|
| Rewritten condition `rating > 20/3.0` | Seq Scan | 301,138.05 | 358,601.64 |
| Expression index on `(rating*3)` | Seq Scan | 338,638.26 | 392,137.74 |
| Selective condition `rating > 9.9` (1.5% of rows) | Gather + Parallel Bitmap Heap Scan | 197,406.51 | — |

When 5 million rows are spread across almost all 113,637 pages, a bitmap scan must still visit nearly every page, and it also pays for reading about 5 million index entries. A Sequential Scan reads the same pages once, in order. The index is used again only when the condition is selective (`rating > 9.9`), and on this table size PostgreSQL also runs the scan in parallel with 2 workers.

# 13. Part D – Indexing the Join Column (year)

## 13.1 Objective

The objective of Part D is to analyze the effect of indexes on a join between `cup_matches` and `played_in` on the `year` column.

### Query

```sql
SELECT *
FROM cup_matches, played_in
WHERE cup_matches.year = played_in.year;
```

### Index Creation

```sql
-- D.Q2
CREATE INDEX idx_cup_matches_year ON cup_matches(year);

-- D.Q4
CREATE INDEX idx_played_in_year ON played_in(year);
```

## 13.2 Small Dataset

### Before Index Creation (D.Q1)

PostgreSQL used a Hash Join. The smaller table, `cup_matches`, was read with a Seq Scan and loaded into an in-memory hash table on `year` (1 batch, 192 kB). Then `played_in` was read with a Seq Scan, and each row probed the hash table.

- Execution Plan: Hash Join (Seq Scan on both tables).
- Estimated Cost: 67,090.49.
- Actual Rows Returned: 5,852,440.
- Execution Time: 1,714.840 ms.

### After Index on cup_matches.year (D.Q2)

PostgreSQL kept the same Hash Join. The new index was not used.

- Execution Plan: Hash Join (Seq Scan on both tables).
- Estimated Cost: 67,090.49.
- Actual Rows Returned: 5,852,440.
- Execution Time: 2,249.246 ms.

### After Indexes on Both year Columns (D.Q4)

PostgreSQL kept the same Hash Join. Neither index was used.

- Execution Plan: Hash Join (Seq Scan on both tables).
- Estimated Cost: 67,089.14.
- Actual Rows Returned: 5,852,440.
- Execution Time: 3,232.717 ms.

### Results Comparison

| Metric | No Index (D.Q1) | Index on cup_matches.year (D.Q2) | Both Indexes (D.Q4) |
|---|---:|---:|---:|
| Execution Plan | Hash Join | Hash Join | Hash Join |
| Estimated Cost | 67,090.49 | 67,090.49 | 67,089.14 |
| Actual Rows | 5,852,440 | 5,852,440 | 5,852,440 |
| Execution Time | 1,714.840 ms | 2,249.246 ms | 3,232.717 ms |

To show that PostgreSQL considered the index plans and rejected them, the other join algorithms were forced with `SET`:

| Plan (forced) | Uses an Index | Estimated Cost |
|---|---|---:|
| Hash Join (chosen) | No | 67,090.49 |
| Nested Loop + Memoize + Index Scan on cup_matches.year | Yes | 74,721.75 |
| Merge Join, one index (D.Q2) | Yes | 93,573.79 |
| Merge Join, both indexes (D.Q4) | Yes | 90,529.36 |

### Discussion

The indexes did not change the execution plan in D.Q2 or D.Q4.

- The query has no filter. Every row of both tables takes part in the join, so an index cannot reduce the amount of data that must be read. Reading each table once and building one hash table is the cheapest approach.
- The `year` column has only 27 distinct values, so each year matches about 99 matches and 2,184 players. The join produces 5.85 million rows, and producing these rows accounts for most of the cost (5,852,619 × 0.01 ≈ 58,526 of 67,090).
- Index plans need random reads (`random_page_cost = 4`), and the correlation of `year` is only about 0.04, so the same pages are visited many times.
- The small cost change in D.Q4 (67,090.49 → 67,089.14) comes from `ANALYZE` re-sampling the table after the index was created, which changed the estimated join size slightly. It is not an effect of the index, because the plan does not use any index.

The increase in execution time is caused by system conditions and output volume, not by the indexes, since the plan was the same in all three runs.

## 13.3 Large Dataset

On the Large dataset the join would return about 83 trillion rows (555,556 matches × 5,555,556 players per year × 27 years ≈ 8.33 × 10^13). Executing it is not feasible, so Part D on the Large dataset was run with `EXPLAIN` only. Actual rows and execution time are therefore not available.

### Results

| Metric | No Index (D.Q1) | Index on cup_matches.year (D.Q2) | Both Indexes (D.Q4) |
|---|---:|---:|---:|
| Execution Plan | Hash Join | Hash Join | Hash Join |
| Estimated Cost | 953,144,578,803.19 | 953,112,309,645.56 | 953,015,052,726.95 |
| Estimated Rows | 83,326,458,591,027 | 83,332,513,559,307 | 83,322,787,867,446 |

| Plan (forced) | Estimated Cost (D.Q2) | Estimated Cost (D.Q4) |
|---|---:|---:|
| Hash Join (chosen) | 953,112,309,645.56 | 953,015,052,726.95 |
| Merge Join | 1,250,051,394,990.08 | 1,250,212,453,406.31 |
| Nested Loop (parallel, Bitmap Index Scan) | ≈ 2.46 × 10^16 | ≈ 2.46 × 10^16 |

### Discussion

PostgreSQL chose a Hash Join with two Seq Scans in all three cases, and neither year index was used. The cost differences are below 0.02% and come from `ANALYZE` re-sampling after each `CREATE INDEX`, not from the indexes.

The reasons are the same as in the Small dataset, at a larger scale. All rows must be read, and the output rows dominate the cost (8.33 × 10^13 × 0.01 ≈ 87% of the total). The Merge Join is about 31% more expensive, and the Nested Loop is about 25,800 times more expensive.

Two observations appear only on the Large dataset:

- **The Hash Join startup cost begins with 10,000,000,000.** This is PostgreSQL's internal `disable_cost` penalty. It was not caused by our script: no `Disabled: true` line appears on these nodes. PostgreSQL adds it automatically when the largest bucket of the hash table does not fit in memory (`work_mem` 4 MB × `hash_mem_multiplier` 2 = 8 MB). Because `year` has only 27 values, one bucket holds about 555,000 rows, and rows with the same key cannot be split into batches. Even with this penalty, the Hash Join remains the cheapest plan. With `SET work_mem = '1GB'` the penalty disappears.
- **The forced Nested Loop becomes a parallel plan** (Gather + 2 workers with a Bitmap Index Scan), instead of the Memoize + Index Scan plan used on the Small dataset.

---

# Additions to "Overall Results Comparison"

## Part C – Rating Index

| Dataset | Before Cost | After Cost | Before Plan | After Plan |
|---|---:|---:|---|---|
| Small | 61.20 | 61.20 | Seq Scan | Seq Scan |
| Large | 338,638.26 | 338,638.26 | Seq Scan | Seq Scan |

**Observation:**

The index on `rating` was not used in either dataset because the condition applies an expression (`rating * 3`) to the column. Rewriting the condition or using an expression index made the index usable on the Small dataset, but on the Large dataset the Seq Scan remained cheaper because about one third of the table is returned.

## Part D – Year Indexes on the Join

| Dataset | No Index | Index on cup_matches.year | Both Indexes | Plan |
|---|---:|---:|---:|---|
| Small | 67,090.49 | 67,090.49 | 67,089.14 | Hash Join |
| Large | 953,144,578,803.19 | 953,112,309,645.56 | 953,015,052,726.95 | Hash Join |

**Observation:**

The Hash Join was chosen in every case, and the year indexes were never used. The join has no filter and uses a low-cardinality key (27 years), so every row must be read and the result is very large.

# Additions to "Final Conclusion"

In Part C, the index on `rating` was not used because the column appears inside an expression. An index on a column does not help a condition on a function of that column, unless the condition is rewritten so the column stands alone or an expression index is created. Even then, the index is only chosen when the condition is selective enough.

In Part D, indexes on the join column were not used on either dataset. Indexes help a join when they allow the database to skip most of a table. They do not help a full join on a low-cardinality column, where every row must be read and millions (or trillions) of rows are produced.
