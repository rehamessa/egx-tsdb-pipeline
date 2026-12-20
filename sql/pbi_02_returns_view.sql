CREATE OR REPLACE VIEW v_market_returns AS
SELECT
    ticker,
    trade_date,
    open, high, low, close, volume,
    close * volume AS traded_value,
    close / LAG(close) OVER (PARTITION BY ticker ORDER BY trade_date) - 1 AS daily_return
FROM market_prices;

SELECT ticker, trade_date, close, daily_return
FROM v_market_returns
WHERE ticker = 'COMI.CA'
ORDER BY trade_date DESC
LIMIT 5;