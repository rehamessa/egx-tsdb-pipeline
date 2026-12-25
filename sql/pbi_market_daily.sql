CREATE OR REPLACE VIEW v_market_daily AS
SELECT
    trade_date,
    AVG(daily_return) AS market_return,
    SUM(traded_value) AS traded_value
FROM v_market_returns
WHERE daily_return IS NOT NULL
GROUP BY trade_date
HAVING COUNT(*) >= 15;

SELECT * FROM v_market_daily ORDER BY trade_date DESC LIMIT 5;