
-- =========================================
-- PART B: SMALL DATASET
-- Query: Find players whose name contains 'pele'
-- =========================================

-- Remove existing indexes before testing
DROP INDEX IF EXISTS idx_pos;
DROP INDEX IF EXISTS idx_name;

-- B.Q1: Execution Plan Before Creating Index
ANALYZE played_in;

EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE name LIKE '%pele%';

-- B.Q2: Create Index
CREATE INDEX idx_name
ON played_in(name);

ANALYZE played_in;

-- B.Q3: Execution Plan After Creating Index
EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE name LIKE '%pele%';
