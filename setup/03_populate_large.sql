
DO $$
DECLARE
    batch_start INT;
    batch_end INT;
    batch_size INT := 500000;

BEGIN
    FOR batch IN 0..29 LOOP

        batch_start := batch * batch_size + 1;
        batch_end := (batch + 1) * batch_size;

        INSERT INTO cup_matches
            (mid, round, year, num_ratings, rating)
        SELECT
            i,
            (ARRAY['32nd', '16th', 'quarter_final',
                   'SemiFinal', 'Final'])[((i - 1) % 5) + 1],
            2000 + ((i - 1) % 27),
            100 + ((i * 37) % 9901),
            ((i * 7) % 101) / 10.0
        FROM generate_series(batch_start, batch_end) AS g(i);

        COMMIT;

    END LOOP;
END $$;



DO $$
DECLARE
    batch_start INT;
    batch_end INT;
    batch_size INT := 100000;

BEGIN
    FOR batch IN 0..149 LOOP

        batch_start := batch * batch_size + 1;
        batch_end := (batch + 1) * batch_size;

        INSERT INTO played_in (mid, name, year, position)
        SELECT
            m.mid,
            CASE
                WHEN m.mid <= 250000 AND j = 1
                THEN 'pele_1'
                ELSE 'Player_' || j
            END,
            m.year,
            ((j - 1) % 11) + 1
        FROM cup_matches AS m
        CROSS JOIN generate_series(1, 10) AS p(j)
        WHERE m.mid BETWEEN batch_start AND batch_end;

        COMMIT;

    END LOOP;
END $$;


ANALYZE cup_matches;
ANALYZE played_in;