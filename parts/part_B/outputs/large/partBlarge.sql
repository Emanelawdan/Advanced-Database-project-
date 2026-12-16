--1.
DROP INDEX IF EXISTS idx_pos;
DROP INDEX IF EXISTS idx_name;

ANALYZE played_in;

EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE name LIKE '%pele%';

--2.
CREATE INDEX idx_name
ON played_in(name);

ANALYZE played_in;

--3.
EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE name LIKE '%pele%';
