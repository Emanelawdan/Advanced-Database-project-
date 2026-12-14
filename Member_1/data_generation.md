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