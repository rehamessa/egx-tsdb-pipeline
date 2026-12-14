-- Start clean so the script can be re-run anytime
DROP TABLE IF EXISTS daily_prices, tickers;

-- Parent table: the list of valid stocks
CREATE TABLE tickers (
    ticker TEXT PRIMARY KEY,
    name   TEXT
);
INSERT INTO tickers VALUES ('COMI.CA', 'Commercial International Bank');

-- Child table: every price must point to a known ticker
CREATE TABLE daily_prices (
    ticker     TEXT REFERENCES tickers(ticker),   -- foreign key = referential integrity
    trade_date DATE,
    close      NUMERIC(12,4) CHECK (close > 0),   -- no zero or negative prices
    PRIMARY KEY (ticker, trade_date)
);

-- Test 1: valid row -> should pass
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-02', 74.89);

-- Test 2: unknown ticker -> foreign key violation (no orphan rows)
INSERT INTO daily_prices VALUES ('XXXX.CA', '2024-01-02', 10.00);

-- Test 3: negative price -> check constraint violation
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-03', -5);

-- Test 4: delete a ticker that still has prices -> blocked by the foreign key
DELETE FROM tickers WHERE ticker = 'COMI.CA';

SELECT 'final' AS test, count(*) FROM daily_prices;  -- expect 1