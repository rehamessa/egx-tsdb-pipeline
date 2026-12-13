-- Start clean so the script can be re-run anytime
DROP TABLE IF EXISTS daily_prices;

CREATE TABLE daily_prices (
    ticker     TEXT,
    trade_date DATE,
    close      NUMERIC(12,4),
    PRIMARY KEY (ticker, trade_date)   -- one row per stock per day
);

-- Test 1: inside a transaction
-- The duplicate fails, so the WHOLE transaction rolls back
BEGIN;
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-02', 74.89);
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-03', 73.90);
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-02', 99.99);  -- duplicate day
COMMIT;  -- Postgres answers ROLLBACK

SELECT 'after transaction' AS test, count(*) FROM daily_prices;  -- expect 0

-- Test 2: no transaction (autocommit)
-- Each INSERT commits on its own, so we get partial data
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-02', 74.89);
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-03', 73.90);
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-02', 99.99);  -- duplicate day

SELECT 'autocommit' AS test, count(*) FROM daily_prices;  -- expect 2