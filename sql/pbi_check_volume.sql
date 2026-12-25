SELECT
    ticker,
    volume,
    ROUND(traded_value / 1e6) AS value_million,
    ROUND(100 * daily_return::numeric, 1) AS return_pct
FROM v_market_returns
WHERE trade_date = '2026-12-16'
ORDER BY traded_value DESC
LIMIT 5;