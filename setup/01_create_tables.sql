CREATE TABLE cup_matches (
    mid INT PRIMARY KEY,
    round VARCHAR(20),
    year INT,
    num_ratings INT,
    rating NUMERIC(3,1)
);


CREATE TABLE played_in (
    mid INT REFERENCES cup_matches(mid),
    name VARCHAR(50),
    year INT,
    position INT,
    PRIMARY KEY (mid, name)
);
