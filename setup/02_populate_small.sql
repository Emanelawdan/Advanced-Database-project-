INSERT INTO cup_matches (mid, round, year, num_ratings, rating)
SELECT
    i,
    (ARRAY['32nd', '16th', 'quarter_final', 'SemiFinal', 'Final'])[((i - 1) % 5) + 1],
    2000 + ((i - 1) % 27),
    100 + ((i * 37) % 9901),
    ((i * 7) % 101) / 10.0
FROM generate_series(1, 2680) AS g(i);

INSERT INTO played_in (mid, name, year, position)
SELECT
    m.mid,
    CASE
        WHEN m.mid <= 118 AND j = 1
        THEN 'pele_1'
        ELSE 'Player_' || j
    END,
    m.year,
    ((j - 1) % 11) + 1
FROM cup_matches AS m
CROSS JOIN generate_series(1, 22) AS p(j);

ANALYZE cup_matches;
ANALYZE played_in;