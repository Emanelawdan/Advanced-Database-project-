DROP INDEX IF EXISTS idx_pos;
-- =========================================
-- PART B: SMALL DATASET
-- Query: Find players whose name contains 'pele'
-- =========================================


-- =========================================
-- Preparation: Check Existing Indexes
-- =========================================

SELECT indexname, indexdef
FROM pg_indexes
WHERE tablename = 'played_in';


-- =========================================
-- B.Q1: Execution Plan Before Creating Index
-- =========================================

ANALYZE played_in;

EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE name LIKE '%pele%';


-- =========================================
-- B.Q2: Estimated Cost Before Creating Index
-- =========================================

-- Read the estimated cost from the EXPLAIN ANALYZE
-- output above.


-- =========================================
-- B.Q3: Create Index and Run Query Again
-- =========================================

CREATE INDEX idx_name
ON played_in(name);

ANALYZE played_in;

EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE name LIKE '%pele%';

ANALYZE played_in;

EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE name LIKE '%pele%';


-- =========================================
-- B.Q4: Estimated Cost After Creating Index
-- =========================================

-- Read the estimated cost from the EXPLAIN ANALYZE
-- output above.


-- =========================================
-- B.Q5: Compare Before and After
-- =========================================

-- Compare the execution plans and estimated costs
-- before and after creating the index.