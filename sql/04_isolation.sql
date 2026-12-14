-- dblink opens a SECOND connection = plays the role of T2
CREATE EXTENSION IF NOT EXISTS dblink;

-- Start clean: 2 known rows
TRUNCATE daily_prices;
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-02', 74.89),
                                ('COMI.CA', '2024-01-03', 73.90);

-- Test 1: READ COMMITTED (Postgres default)
-- Each query sees the latest committed data -> phantom read
BEGIN ISOLATION LEVEL READ COMMITTED;
SELECT 'RC before' AS test, count(*) FROM daily_prices;           -- 2

SELECT dblink_exec('dbname=boursa user=boursa',                    -- T2 inserts and commits
  $$INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-04', 75.00)$$);

SELECT 'RC after' AS test, count(*) FROM daily_prices;            -- 3 (phantom!)
COMMIT;

-- Test 2: REPEATABLE READ (a snapshot in Postgres)
-- The transaction keeps seeing the data as of its first query
BEGIN ISOLATION LEVEL REPEATABLE READ;
SELECT 'RR before' AS test, count(*) FROM daily_prices;           -- 3

SELECT dblink_exec('dbname=boursa user=boursa',                    -- T2 inserts and commits
  $$INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-08', 74.75)$$);

SELECT 'RR after' AS test, count(*) FROM daily_prices;            -- still 3
COMMIT;

SELECT 'after commit' AS test, count(*) FROM daily_prices;        -- 4