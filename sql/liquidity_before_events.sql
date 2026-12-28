-- Does liquidity change in the 5 trading days before each event?
-- ratio = traded value of a day / median traded value of the ~61 trading days around it
-- ratio 1.00 = a normal day, 0.80 = 20% below normal, 1.20 = 20% above normal

DROP VIEW IF EXISTS v_liquidity_before_events;
DROP MATERIALIZED VIEW IF EXISTS mv_market_liquidity;

-- Step 1: one row per trading day for the whole market, with its ratio
CREATE MATERIALIZED VIEW mv_market_liquidity AS
WITH daily AS (
    SELECT trade_date,
           sum(traded_value) AS traded_value,
           row_number() OVER (ORDER BY trade_date) AS day_no
    FROM v_market_returns
    WHERE volume > 0
    GROUP BY trade_date
    HAVING count(*) >= 15          -- skip days where most tickers are missing
)
SELECT d.trade_date, d.day_no, d.traded_value,
       d.traded_value / m.median_value AS ratio
FROM daily d
CROSS JOIN LATERAL (
    SELECT percentile_cont(0.5) WITHIN GROUP (ORDER BY n.traded_value) AS median_value
    FROM daily n
    WHERE n.day_no BETWEEN d.day_no - 30 AND d.day_no + 30
) m;

-- Step 2: one row per event, average ratio of the last 5 trading days before it
CREATE VIEW v_liquidity_before_events AS
SELECT e.event_type, e.event_date, avg(w.ratio) AS ratio_before
FROM calendar_events e
CROSS JOIN LATERAL (
    SELECT l.ratio
    FROM mv_market_liquidity l
    WHERE l.trade_date < e.event_date
    ORDER BY l.trade_date DESC
    LIMIT 5
) w
GROUP BY e.event_type, e.event_date;

-- Result A: summary per event type, next to the average of all days
SELECT event_type,
       count(*)                                  AS events,
       round(avg(ratio_before)::numeric, 2)      AS avg_ratio,
       count(*) FILTER (WHERE ratio_before < 1)  AS events_below_normal
FROM v_liquidity_before_events
GROUP BY event_type
UNION ALL
SELECT 'ALL DAYS', count(*), round(avg(ratio)::numeric, 2), count(*) FILTER (WHERE ratio < 1)
FROM mv_market_liquidity
ORDER BY event_type;

-- Result B: each Ramadan and Eid on its own
SELECT event_type, event_date, round(ratio_before::numeric, 2) AS ratio_before
FROM v_liquidity_before_events
WHERE event_type <> 'quarter_end'
ORDER BY event_type, event_date;
