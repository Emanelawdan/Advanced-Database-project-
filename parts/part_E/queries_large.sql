-- Part E on the large data (cup_db_big)
-- E.Q1
EXPLAIN ANALYZE SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;
-- E.Q2: disable the join used in E.Q1 (Hash Join)
SET enable_hashjoin = off;
EXPLAIN ANALYZE SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;
-- E.Q3: on the large data E.Q2 used Merge Join, so disable it too
SET enable_mergejoin = off;
SET statement_timeout = '60min';
EXPLAIN ANALYZE SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;
RESET ALL;
