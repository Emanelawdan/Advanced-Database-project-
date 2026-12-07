-- =====================================================================
-- parts/part_D/queries.sql  -  Part D: impact of indexes on a join on year
-- Schema: setup/01_create_tables.sql (cup_matches, played_in)
-- Run from the repo root in Windows cmd (output + notices go to the file):
--   small: psql -U postgres -d <db> -f parts\part_D\queries.sql > parts\part_D\outputs\small\partD_output.txt 2>&1
--   large: psql -U postgres -d <db> -v do_analyze=false -f parts\part_D\queries.sql > parts\part_D\outputs\large\partD_output.txt 2>&1
--   !! On the large data the join returns ~8e13 rows: EXPLAIN ANALYZE would
--   !! never finish, so do_analyze=false is REQUIRED there (EXPLAIN only).
-- The script drops the indexes it creates at the end, so Part E is not affected.
-- =====================================================================
\set ON_ERROR_STOP on
\pset pager off
SET jit = off;
\if :{?do_analyze} \else \set do_analyze true \endif

-- clean start: no year indexes (only the primary-key indexes)
DROP INDEX IF EXISTS idx_cup_matches_year;
DROP INDEX IF EXISTS idx_played_in_year;
ANALYZE cup_matches;
ANALYZE played_in;
SELECT tablename, indexname, indexdef FROM pg_indexes
WHERE tablename IN ('cup_matches','played_in') ORDER BY 1,2;

-- facts used in the justification
SELECT relname, relpages, reltuples::bigint FROM pg_class
WHERE relname IN ('cup_matches','played_in');
SELECT tablename, attname, n_distinct, correlation FROM pg_stats
WHERE tablename IN ('cup_matches','played_in') AND attname = 'year';
SELECT current_setting('work_mem') AS work_mem;

-- ================= D.Q1 : no index on year =================
\qecho '=== D.Q1  (no index on year) ==='
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
\if :do_analyze
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
\endif

-- ================= D.Q2 : index on cup_matches.year =================
\qecho '=== D.Q2  (index on cup_matches.year) ==='
CREATE INDEX idx_cup_matches_year ON cup_matches (year);
ANALYZE cup_matches;
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
\if :do_analyze
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
\endif

\qecho '--- D.Q3 evidence: cost of the plans that WOULD use the index (forced) ---'
-- (a) Merge Join (hash join + nested loop disabled)
SET enable_hashjoin = off;
SET enable_nestloop = off;
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
RESET enable_nestloop;
-- (b) Nested Loop with index lookups (hash join + merge join disabled)
SET enable_mergejoin = off;
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
RESET enable_hashjoin;
RESET enable_mergejoin;

-- ================= D.Q4 : add index on played_in.year =================
\qecho '=== D.Q4  (indexes on cup_matches.year AND played_in.year) ==='
CREATE INDEX idx_played_in_year ON played_in (year);
ANALYZE played_in;
SELECT tablename, indexname, indexdef FROM pg_indexes
WHERE tablename IN ('cup_matches','played_in') ORDER BY 1,2;
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
\if :do_analyze
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
\endif

\qecho '--- D.Q5 evidence: forced alternatives with both indexes ---'
-- (a) Merge Join (hash join + nested loop disabled)
SET enable_hashjoin = off;
SET enable_nestloop = off;
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
RESET enable_nestloop;
-- (b) Nested Loop with index lookups (hash join + merge join disabled)
SET enable_mergejoin = off;
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.year = played_in.year;
RESET enable_hashjoin;
RESET enable_mergejoin;

-- size of the join result (why it is so expensive whatever the plan)
SELECT sum(c.cnt * p.cnt) AS join_result_rows
FROM (SELECT year, count(*) cnt FROM cup_matches GROUP BY year) c
JOIN (SELECT year, count(*) cnt FROM played_in  GROUP BY year) p USING (year);

-- ================= cleanup so Part E is not affected =================
DROP INDEX IF EXISTS idx_cup_matches_year;
DROP INDEX IF EXISTS idx_played_in_year;
ANALYZE cup_matches;
ANALYZE played_in;
