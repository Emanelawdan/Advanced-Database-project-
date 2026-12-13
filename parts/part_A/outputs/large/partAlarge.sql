--1.
DROP INDEX IF EXISTS idx_pos;
DROP INDEX IF EXISTS idx_name;

ANALYZE played_in;

EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE position = 1;

--2.
CREATE INDEX idx_pos
ON played_in(position);

ANALYZE played_in;

--3.
EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE position = 1;
