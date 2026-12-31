-- Fix two data problems before any return is calculated.
-- 1) Splits and bonus shares that Yahoo did not adjust. The EGX daily limit is 20%,
--    so a move above 25% is treated as a data problem, not a real gain or loss.
--    That day gets no return, and older prices are scaled to match the newer ones.
-- 2) Days when a stock did not trade and its price did not move: no return, not 0%.
-- The original data stays in v_market_returns_raw. Safe to run more than once.

BEGIN;

DO $$
DECLARE
    cols text;
BEGIN
    IF to_regclass('v_market_returns_raw') IS NULL THEN
        ALTER VIEW v_market_returns RENAME TO v_market_returns_raw;
    END IF;

    -- Same columns, order and types as before, so Power BI only needs a Refresh
    SELECT string_agg(
               CASE
                   WHEN attname IN ('open', 'high', 'low', 'close') THEN
                       format('(%1$I * factor)::%2$s AS %1$I', attname, format_type(atttypid, atttypmod))
                   WHEN attname = 'daily_return' THEN
                       'CASE WHEN is_split OR (volume = 0 AND daily_return = 0) THEN NULL ELSE daily_return END AS daily_return'
                   ELSE quote_ident(attname)
               END, ', ' ORDER BY attnum)
    INTO cols
    FROM pg_attribute
    WHERE attrelid = 'v_market_returns_raw'::regclass AND attnum > 0 AND NOT attisdropped;

    EXECUTE 'CREATE OR REPLACE VIEW v_market_returns AS
        WITH marked AS (
            SELECT *, coalesce(abs(daily_return) > 0.25, false) AS is_split
            FROM v_market_returns_raw
        ), scaled AS (
            -- multiply every split that comes AFTER this day
            SELECT *, exp(coalesce(sum(CASE WHEN is_split THEN ln((1 + daily_return)::float8) END) OVER (
                          PARTITION BY ticker ORDER BY trade_date DESC
                          ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING), 0)) AS factor
            FROM marked
        )
        SELECT ' || cols || ' FROM scaled';

    -- The market average must read the fixed view
    EXECUTE 'CREATE OR REPLACE VIEW v_market_daily AS '
        || replace(pg_get_viewdef('v_market_daily'::regclass), 'v_market_returns_raw', 'v_market_returns');
END $$;

COMMIT;

\echo '=== 1) Moves above 25% that are left. Expect 0 ==='
SELECT count(*) AS moves_left FROM v_market_returns WHERE abs(daily_return) > 0.25;

\echo '=== 2) Days without a return, per stock ==='
SELECT ticker,
       count(*) FILTER (WHERE abs(daily_return) > 0.25)            AS split_days,
       count(*) FILTER (WHERE volume = 0 AND daily_return = 0)     AS no_trade_days,
       count(*) FILTER (WHERE volume = 0 AND daily_return = 0
                          AND trade_date >= '2026-01-01')          AS no_trade_2026,
       count(*)                                                    AS all_days
FROM v_market_returns_raw
GROUP BY ticker
HAVING count(*) FILTER (WHERE abs(daily_return) > 0.25 OR (volume = 0 AND daily_return = 0)) > 0
ORDER BY no_trade_days DESC, ticker;

\echo '=== 3) Market Return before and after, whole period ==='
SELECT round(100 * (exp(sum(ln(1 + old_r))) - 1)::numeric, 1) AS before_pct,
       round(100 * (exp(sum(ln(1 + new_r))) - 1)::numeric, 1) AS after_pct
FROM (SELECT trade_date, avg(daily_return)::float8 AS old_r FROM v_market_returns_raw GROUP BY 1) o
JOIN (SELECT trade_date, market_return::float8 AS new_r FROM v_market_daily) n USING (trade_date);
