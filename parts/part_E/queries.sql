-- Part E: manipulating the query optimizer
-- Run on a database with only the primary keys (no extra indexes).
-- E.Q1
EXPLAIN ANALYZE SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;
-- E.Q2: disable the join algorithm used in E.Q1
SET enable_hashjoin = off;
EXPLAIN ANALYZE SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;
-- E.Q3: also disable the join algorithm used in E.Q2
SET enable_nestloop = off;
EXPLAIN ANALYZE SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;
RESET ALL;
