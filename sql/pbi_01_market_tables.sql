DROP TABLE IF EXISTS market_prices CASCADE;
DROP TABLE IF EXISTS market_tickers CASCADE;

CREATE TABLE market_tickers (
    ticker       text PRIMARY KEY,
    company_name text NOT NULL,
    sector       text NOT NULL
);

CREATE TABLE market_prices (
    ticker     text    NOT NULL REFERENCES market_tickers(ticker),
    trade_date date    NOT NULL,
    open       numeric,
    high       numeric,
    low        numeric,
    close      numeric NOT NULL CHECK (close > 0),
    adj_close  numeric,
    volume     numeric,
    PRIMARY KEY (ticker, trade_date)
);

COPY market_tickers FROM '/tmp/tickers.csv' WITH (FORMAT csv, HEADER true);
COPY market_prices  FROM '/tmp/prices.csv'  WITH (FORMAT csv, HEADER true);

-- Drop symbols with no usable history
DELETE FROM market_prices  WHERE ticker = '^CASE30';
DELETE FROM market_tickers WHERE ticker IN ('^CASE30', 'ESRS.CA');

SELECT ticker, COUNT(*) AS days, MIN(trade_date), MAX(trade_date)
FROM market_prices GROUP BY ticker ORDER BY ticker;