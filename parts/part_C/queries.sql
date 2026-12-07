-- =====================================================================
-- parts/part_C/queries.sql  -  Part C: index on rating vs. predicate rating*3 > 20
-- Schema: setup/01_create_tables.sql (cup_matches, played_in)
-- Run from the repo root in Windows cmd (output + notices go to the file):
--   small: psql -U postgres -d <db> -f parts\part_C\queries.sql > parts\part_C\outputs\small\partC_output.txt 2>&1
--   large: psql -U postgres -d <db> -f parts\part_C\queries.sql > parts\part_C\outputs\large\partC_output.txt 2>&1
-- The script drops the indexes it creates at the end, so Part E is not affected.
-- =====================================================================
\set ON_ERROR_STOP on
\pset pager off
SET jit = off;   -- keeps EXPLAIN output clean (JIT lines add nothing here)

-- clean start: make sure no index on rating exists (only the PK index)
DROP INDEX IF EXISTS idx_cup_matches_rating;
DROP INDEX IF EXISTS idx_cup_matches_rating_x3;
ANALYZE cup_matches;
\qecho '--- indexes on cup_matches before Part C ---'
SELECT indexname, indexdef FROM pg_indexes WHERE tablename = 'cup_matches';

-- table size facts used in the justification (pages, rows)
SELECT relname, relpages, reltuples::bigint
FROM pg_class WHERE relname = 'cup_matches';
SELECT current_setting('seq_page_cost')  AS seq_page_cost,
       current_setting('random_page_cost') AS random_page_cost,
       current_setting('cpu_tuple_cost')  AS cpu_tuple_cost,
       current_setting('cpu_operator_cost') AS cpu_operator_cost;

-- ================= C.Q1 + C.Q2 : plan and estimated cost, no index =================
\qecho '=== C.Q1 / C.Q2  (no index) ==='
EXPLAIN SELECT * FROM cup_matches WHERE rating*3 > 20;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM cup_matches WHERE rating*3 > 20;

-- ================= C.Q3 + C.Q4 : create index on rating =================
\qecho '=== C.Q3 / C.Q4  (B-tree index on rating) ==='
CREATE INDEX idx_cup_matches_rating ON cup_matches (rating);
ANALYZE cup_matches;
SELECT indexname, indexdef FROM pg_indexes WHERE tablename = 'cup_matches';
EXPLAIN SELECT * FROM cup_matches WHERE rating*3 > 20;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM cup_matches WHERE rating*3 > 20;

-- ================= Supporting evidence for C.Q5 (put in the justification) =================
\qecho '=== C.Q5 evidence 1: even with seq scan disabled the index is NOT usable for rating*3 ==='
SET enable_seqscan = off;
EXPLAIN SELECT * FROM cup_matches WHERE rating*3 > 20;
RESET enable_seqscan;

\qecho '=== C.Q5 evidence 2: same condition rewritten so the column is alone (rating > 20/3) ==='
EXPLAIN SELECT * FROM cup_matches WHERE rating > 20/3.0;
\qecho '--- forcing the index for the rewritten query, to compare its cost ---'
SET enable_seqscan = off;
EXPLAIN SELECT * FROM cup_matches WHERE rating > 20/3.0;
RESET enable_seqscan;

\qecho '=== C.Q5 evidence 3: a selective version of the rewritten query (index is chosen) ==='
EXPLAIN SELECT * FROM cup_matches WHERE rating > 9.9;

\qecho '=== C.Q5 evidence 4: expression index on (rating*3) matches the original predicate ==='
CREATE INDEX idx_cup_matches_rating_x3 ON cup_matches ((rating*3));
ANALYZE cup_matches;
EXPLAIN SELECT * FROM cup_matches WHERE rating*3 > 20;
SET enable_seqscan = off;
EXPLAIN SELECT * FROM cup_matches WHERE rating*3 > 20;
RESET enable_seqscan;

-- selectivity of the predicate (fraction of rows returned)
SELECT count(*) FILTER (WHERE rating*3 > 20) AS rows_returned,
       count(*) AS total_rows,
       round(100.0 * count(*) FILTER (WHERE rating*3 > 20) / count(*), 1) AS pct
FROM cup_matches;

-- ================= cleanup so Parts D/E are not affected =================
DROP INDEX IF EXISTS idx_cup_matches_rating_x3;
DROP INDEX IF EXISTS idx_cup_matches_rating;
ANALYZE cup_matches;
SELECT indexname, indexdef FROM pg_indexes WHERE tablename = 'cup_matches';
