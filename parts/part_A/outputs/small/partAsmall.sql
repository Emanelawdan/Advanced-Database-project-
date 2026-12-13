
-- ==========================================
-- Member 1: Populate Small Dataset
-- ==========================================

-- Insert 58,960 players into played_in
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


-- Update table statistics
ANALYZE played_in;


-- ==========================================
-- Verification Queries
-- ==========================================

-- Check the number of players
SELECT COUNT(*) FROM played_in;

-- Check the number of matches
SELECT COUNT(*) FROM cup_matches;

-- Check generate_series output
SELECT COUNT(*) FROM generate_series(1, 22);


-- ==========================================
-- Debugging: Preview Generated Player Data
-- ==========================================

SELECT
    m.mid,
    CASE
        WHEN m.mid <= 118 AND p.j = 1 THEN 'pele_1'
        ELSE 'Player_' || p.j
    END AS name,
    m.year,
    ((p.j - 1) % 11) + 1 AS position
FROM cup_matches AS m
CROSS JOIN generate_series(1, 22) AS p(j)
LIMIT 10;


-- ==========================================
-- Debugging: Check played_in Table Structure
-- ==========================================

SELECT
    table_schema,
    table_name,
    column_name,
    data_type
FROM information_schema.columns
WHERE table_name = 'played_in'
ORDER BY ordinal_position;
