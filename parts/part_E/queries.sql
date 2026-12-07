-- Part E: manipulating the query optimizer
-- E.Q1
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;
-- E.Q2
SET enable_hashjoin = off;
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;
-- E.Q3
SET enable_nestloop = off;
EXPLAIN SELECT * FROM cup_matches, played_in WHERE cup_matches.mid = played_in.mid;
RESET ALL;
