# Database Creation and Data Generation

## 1. Database Environment

PostgreSQL 19 was used as the database management system, with pgAdmin used to execute SQL scripts and verify the generated datasets. Two separate databases were created to evaluate query performance at different data sizes.

| Parameter | Description |
|---|---|
| DBMS | PostgreSQL 19 |
| Database management tool | pgAdmin |
| Operating system | Windows |
| RAM | 15.74 GB |
| Small database | cup_db |
| Large database | cup_db_big |

## 2. Database Schema

Two tables were created in each database:

- **cup_matches:** Stores match IDs, tournament rounds, years, number of ratings and match ratings.
- **played_in:** Stores player names, match IDs, years and playing positions.

The `mid` attribute is the primary key of `cup_matches`, while `played_in` uses a composite primary key consisting of `mid` and `name`. A foreign key connects the player records to their corresponding matches.

## 3. Small Dataset Generation

The small dataset was generated using PostgreSQL's `generate_series()` function. Modulo operations were used to generate different tournament rounds, years and ratings.

Player records were generated using a CROSS JOIN that assigns 22 players to each match. The first player in each of the first 118 matches was assigned the name `pele_1` to satisfy the required number of records containing `pele`.

## 4. Large Dataset Generation

Due to the large number of required records, batch processing was used instead of inserting all records in a single transaction.

| Parameter | Match generation | Player generation |
|---|---:|---:|
| Number of batches | 30 | 150 |
| Matches per batch | 500,000 | 100,000 |
| Records per batch | 500,000 | 1,000,000 |
| Total records | 15,000,000 | 150,000,000 |

Each match was assigned 10 player records using a CROSS JOIN. The first player in each of the first 250,000 matches was assigned the name `pele_1`.

A COMMIT statement was executed after each batch to avoid processing the entire dataset within a single transaction.

## 5. Dataset Verification

SQL COUNT queries were executed after data generation to ensure that both datasets satisfied the required number of matches, player records and names containing `pele`.

| Dataset requirement | Small dataset | Large dataset |
|---|---:|---:|
| Matches | 2,680 | 15,000,000 |
| Player records | 58,960 | 150,000,000 |
| Names containing pele | 118 | 250,000 |
| Verification status | Passed | Passed |

Both datasets successfully satisfied the required record counts.

## 6. Large Dataset Generation Time

| Operation | Execution time |
|---|---|
| Match generation | 1 minute and 2 seconds |
| Player generation | 20 minutes and 1 second |
| Total | 21 minutes and 3 seconds |

## 7. Database Statistics

The ANALYZE command was executed on both tables after data generation to update PostgreSQL's statistics. These statistics help the query optimizer select appropriate execution plans during subsequent experiments.

## 8. Data Distribution

The generated datasets use deterministic synthetic values and repeated player names. This ensures reproducibility but may influence query selectivity and index performance. Playing positions range from 1 to 11 in the small dataset and 1 to 10 in the large dataset.

---

# 9. Query Performance Analysis and Indexing

## 9.1 Objective

This section evaluates the effect of database indexing on query performance using the Small and Large datasets.

Two queries were tested using PostgreSQL's `EXPLAIN ANALYZE` command. For each query, the execution plan, estimated cost, actual number of returned rows, and execution time were recorded before and after creating the corresponding B-tree index.

The experiments were performed on the `played_in` table.

# 10. Part A – Indexing the Position Column

## 10.1 Objective

The objective of Part A is to analyze the effect of creating an index on the `position` column when retrieving players whose position is equal to 1.

### Query

```sql
SELECT *
FROM played_in
WHERE position = 1;
```

### Index Creation

```sql
CREATE INDEX idx_pos ON played_in(position);
```

## 10.2 Small Dataset

### Before Index Creation

PostgreSQL used a Sequential Scan to examine the table and retrieve records where `position = 1`.

- Execution Plan: Sequential Scan (Seq Scan).
- Estimated Cost: 1113.00.
- Actual Rows Returned: 5,360.
- Execution Time: 4.174 ms.

### After Index Creation

PostgreSQL changed the execution plan to a Bitmap Heap Scan with a Bitmap Index Scan.

The index was used to identify matching records before retrieving them from the table.

- Execution Plan: Bitmap Heap Scan with Bitmap Index Scan.
- Estimated Cost: 504.59.
- Actual Rows Returned: 5,360.
- Execution Time: 1.400 ms.

### Results Comparison

| Metric | Before Index | After Index |
|---|---:|---:|
| Execution Plan | Seq Scan | Bitmap Heap Scan |
| Estimated Cost | 1113.00 | 504.59 |
| Actual Rows | 5,360 | 5,360 |
| Execution Time | 4.174 ms | 1.400 ms |

### Discussion

Creating the index improved query performance on the Small dataset.

The estimated cost decreased from 1113.00 to 504.59, while execution time decreased from 4.174 ms to 1.400 ms.

The execution plan also changed from a Sequential Scan to a Bitmap Index Scan followed by a Bitmap Heap Scan.

This indicates that using the index was more efficient than scanning the entire table for this query.

## 10.3 Large Dataset

### Before Index Creation

PostgreSQL used a Sequential Scan to examine the `played_in` table.

- Execution Plan: Sequential Scan (Seq Scan).
- Estimated Cost: 2,830,417.00.
- Actual Rows Returned: 15,000,000.
- Execution Time: 9,197.075 ms.

### After Index Creation

PostgreSQL continued using a Sequential Scan even after the index was created.

- Execution Plan: Sequential Scan (Seq Scan).
- Estimated Cost: 2,830,417.00.
- Actual Rows Returned: 15,000,000.
- Execution Time: 10,247.021 ms.

### Results Comparison

| Metric | Before Index | After Index |
|---|---:|---:|
| Execution Plan | Seq Scan | Seq Scan |
| Estimated Cost | 2,830,417.00 | 2,830,417.00 |
| Actual Rows | 15,000,000 | 15,000,000 |
| Execution Time | 9,197.075 ms | 10,247.021 ms |

### Discussion

The index did not change the execution plan or estimated cost on the Large dataset.

The query returned 15 million records, representing approximately 10% of the table. PostgreSQL estimated that scanning the entire table was more efficient than retrieving such a large number of records through the index.

The actual execution time increased slightly after index creation. However, execution time can vary depending on caching and system conditions, so this difference does not necessarily indicate that the index caused slower performance.

# 11. Part B – Indexing the Name Column

## 11.1 Objective

The objective of Part B is to analyze the effect of creating an index on the `name` column when searching for player names containing the word `pele`.

### Query

```sql
SELECT *
FROM played_in
WHERE name LIKE '%pele%';
```

### Index Creation

```sql
CREATE INDEX idx_name ON played_in(name);
```

## 11.2 Small Dataset

### Before Index Creation

PostgreSQL used a Sequential Scan to search the player names for records containing `pele`.

- Execution Plan: Sequential Scan (Seq Scan).
- Estimated Cost: 1113.00.
- Actual Rows Returned: 118.
- Execution Time: 20.447 ms.

### After Index Creation

PostgreSQL continued using a Sequential Scan after the B-tree index was created.

- Execution Plan: Sequential Scan (Seq Scan).
- Estimated Cost: 1113.00.
- Actual Rows Returned: 118.
- Execution Time: 7.194 ms.

### Results Comparison

| Metric | Before Index | After Index |
|---|---:|---:|
| Execution Plan | Seq Scan | Seq Scan |
| Estimated Cost | 1113.00 | 1113.00 |
| Actual Rows | 118 | 118 |
| Execution Time | 20.447 ms | 7.194 ms |

### Discussion

The B-tree index did not change the execution plan or estimated cost.

This is because the search pattern starts with a wildcard (`%pele%`). A regular B-tree index is generally unsuitable for this type of substring search because the beginning of the string is not specified.

Although execution time decreased, the execution plan and estimated cost remained unchanged. The difference may be related to caching and other system conditions rather than index usage.

## 11.3 Large Dataset

### Before Index Creation

PostgreSQL used a Gather operation with a Parallel Sequential Scan. Two parallel workers were planned and launched to scan the table.

- Execution Plan: Gather + Parallel Seq Scan.
- Estimated Cost: 1,756,665.83.
- Actual Rows Returned: 250,000.
- Execution Time: 7,020.036 ms.
- Workers Planned: 2.
- Workers Launched: 2.

### After Index Creation

PostgreSQL continued using a Gather operation with a Parallel Sequential Scan. The B-tree index was not selected for this query.

- Execution Plan: Gather + Parallel Seq Scan.
- Estimated Cost: 1,752,665.83.
- Actual Rows Returned: 250,000.
- Execution Time: 5,126.530 ms.
- Workers Planned: 2.
- Workers Launched: 2.

### Results Comparison

| Metric | Before Index | After Index |
|---|---:|---:|
| Execution Plan | Gather + Parallel Seq Scan | Gather + Parallel Seq Scan |
| Estimated Cost | 1,756,665.83 | 1,752,665.83 |
| Actual Rows | 250,000 | 250,000 |
| Execution Time | 7,020.036 ms | 5,126.530 ms |
| Workers Planned | 2 | 2 |
| Workers Launched | 2 | 2 |

### Discussion

Creating the B-tree index did not change the execution plan. PostgreSQL continued using a Parallel Sequential Scan because the query uses a leading wildcard (`%pele%`).

The estimated cost decreased slightly from 1,756,665.83 to 1,752,665.83, but this does not indicate that the B-tree index was used.

The actual execution time also decreased. However, since the execution plan did not use the B-tree index, the improvement should not be attributed directly to index usage. Caching and other system conditions may have affected the execution time.

# 12. Overall Results Comparison

## 12.1 Part A – Position Index

| Dataset | Before Cost | After Cost | Before Plan | After Plan |
|---|---:|---:|---|---|
| Small | 1113.00 | 504.59 | Seq Scan | Bitmap Heap Scan |
| Large | 2,830,417.00 | 2,830,417.00 | Seq Scan | Seq Scan |

**Observation:**

The position index improved the execution plan and reduced the estimated cost on the Small dataset. However, PostgreSQL did not use the index on the Large dataset because the query returned a relatively large number of records.

## 12.2 Part B – Name Index

| Dataset | Before Cost | After Cost | Before Plan | After Plan |
|---|---:|---:|---|---|
| Small | 1113.00 | 1113.00 | Seq Scan | Seq Scan |
| Large | 1,756,665.83 | 1,752,665.83 | Gather + Parallel Seq Scan | Gather + Parallel Seq Scan |

**Observation:**

The B-tree index on the name column was not used in either dataset. This is because the query starts with a wildcard (`%pele%`), making a regular B-tree index unsuitable for this substring search.

# 13. Final Conclusion

The experiments demonstrate that the effectiveness of database indexing depends on query conditions, dataset size, and the number of records returned.

In Part A, the index on the `position` column improved query performance on the Small dataset. PostgreSQL changed the execution plan from a Sequential Scan to a Bitmap-based plan, and the estimated cost decreased significantly.

However, on the Large dataset, PostgreSQL continued using a Sequential Scan because the query returned 15 million records. Scanning the entire table was estimated to be more efficient than using the index.

In Part B, the B-tree index on the `name` column did not change the execution plan for either dataset. The leading wildcard in the `LIKE '%pele%'` condition made the regular B-tree index unsuitable for the substring search.

The experiments also show that actual execution time can vary between runs due to caching and system conditions. Therefore, execution plans and estimated costs are important when evaluating whether an index was actually selected by the query optimizer.

Overall, creating an index does not always guarantee better query performance. PostgreSQL's query optimizer selects the execution strategy it estimates to be the most efficient based on query conditions, available indexes, table statistics, and data distribution.
