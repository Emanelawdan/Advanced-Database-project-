DROP INDEX IF EXISTS idx_pos;
ANALYZE played_in;

EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE position = 1;

CREATE INDEX idx_pos
ON played_in(position);

ANALYZE played_in;

EXPLAIN ANALYZE
SELECT *
FROM played_in
WHERE position = 1;
