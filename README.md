# Advanced Database Systems Design – Query Optimization Project

Course project for **Advanced Database Systems Design** (Ain Shams University, Dr. Wael Abouelsaadat).

The project studies how the PostgreSQL query optimizer chooses execution plans, and how indexes and planner settings change the plan, the estimated cost and the actual execution time. Every experiment is run twice: once on a small dataset and once on a large dataset (Part F).

## Team Members

| Name                      | Student ID | Responsibility                                                                |
| ------------------------- | ---------- | ----------------------------------------------------------------------------- |
| Eman Tarek Mohamed        | 24P0356    | Database creation, data generation (small and large), Step Three verification |
| Rana Salah Mohammed Fawzy | 24P0389    | Part A and Part B                                                             |
| Fatma Osama Abdelaleem    | 24P0139    | Part C and Part D                                                             |
| Mohamed Hussein Mohamed   | 24P0142    | Part E, final report and submission package                                   |

## Environment

- PostgreSQL 19 with pgAdmin
- Small database: `cup_db`
- Large database: `cup_db_big`

## Database Schema

```
cup_matches(mid, round, year, num_ratings, rating)   -- mid is the primary key
played_in(mid, name, year, position)                 -- (mid, name) is the primary key, mid references cup_matches
```

## Datasets

| Dataset        | Database     | cup_matches |   played_in | Names containing "pele" |
| -------------- | ------------ | ----------: | ----------: | ----------------------: |
| Small          | `cup_db`     |       2,680 |      58,960 |                     118 |
| Large (Part F) | `cup_db_big` |  15,000,000 | 150,000,000 |                 250,000 |

The data is generated inside PostgreSQL with `generate_series()`. The large dataset is inserted in batches with a `COMMIT` after each batch.

## Assignment Parts

| Part | Query                                                                           | Experiment                                                             |
| ---- | ------------------------------------------------------------------------------- | ---------------------------------------------------------------------- |
| A    | `SELECT * FROM played_in WHERE position = 1;`                                   | Effect of an index on `position`                                       |
| B    | `SELECT * FROM played_in WHERE name LIKE '%pele%';`                             | Effect of an index on `name` with a leading wildcard                   |
| C    | `SELECT * FROM cup_matches WHERE rating * 3 > 20;`                              | Effect of an index on `rating` when the column is inside an expression |
| D    | `SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;` | Effect of indexes on the join column `year`                            |
| E    | `SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;`   | Disabling join algorithms with `SET enable_*`                          |

## Repository Structure

```
setup/
  01_create_tables.sql      create the two tables
  02_populate_small.sql     populate the small dataset (cup_db)
  03_populate_large.sql     populate the large dataset (cup_db_big)
  verify_counts.sql         Step Three: row counts and "pele" count
parts/
  part_A/  part_B/          queries and EXPLAIN ANALYZE outputs (outputs/small, outputs/large)
  part_C/  part_D/          queries.sql + outputs/small, outputs/large
  part_E/                   queries.sql, queries_large.sql + outputs/small, outputs/large
report/
  data_generation.md        data generation, Part A and Part B write-up
  report_partC_D.md         Part C and Part D write-up
  report_partE.md           Part E write-up
  screenshots/              verification and query plan screenshots
Readme.txt                  team names and student IDs (required by the assignment)
```

## How to Reproduce

1. Create the two databases in pgAdmin or psql:
   ```sql
   CREATE DATABASE cup_db;
   CREATE DATABASE cup_db_big;
   ```
2. In `cup_db`, run `setup/01_create_tables.sql`, then `setup/02_populate_small.sql`.
3. In `cup_db_big`, run `setup/01_create_tables.sql`, then `setup/03_populate_large.sql`. The script commits after each batch, so run it with autocommit on (the default in pgAdmin and psql). Loading the large dataset can take from about 20 minutes to over an hour, depending on the machine.
4. Run `setup/verify_counts.sql` on each database and check the counts in the Datasets table above.
5. Run the query scripts in `parts/part_A` to `parts/part_E`. Drop the indexes created by one part before starting the next, so that each part starts with only the primary keys.
