-- Is the liquidity change before Ramadan, the Eids and quarter close real, or luck?
-- Run after calendar_events.sql and liquidity_before_events.sql.
--
-- H0: the 5 trading days before the event are like any other 5 trading days.
-- Test: pick the same number of random 5-day windows 10,000 times. The p-value is
-- how often luck alone lands at least as far from normal as the real events did.

CREATE SCHEMA IF NOT EXISTS pbi;

-- 1) One row per event
DROP TABLE IF EXISTS pbi.liquidity_events;
CREATE TABLE pbi.liquidity_events AS
SELECT CASE event_type WHEN 'ramadan'  THEN 'Ramadan'
                       WHEN 'eid_fitr' THEN 'Eid al-Fitr'
                       WHEN 'eid_adha' THEN 'Eid al-Adha'
                       ELSE 'Quarter close' END        AS event_label,
       event_date,
       extract(year FROM event_date - 1)::int          AS event_year,
       ratio_before::float8                            AS ratio_before
FROM v_liquidity_before_events;

-- 2) The test, one row per event type
DROP TABLE IF EXISTS pbi.liquidity_tests;
CREATE TABLE pbi.liquidity_tests AS
WITH windows AS (            -- every possible 5-day window
    SELECT row_number() OVER (ORDER BY day_no) AS window_no, ratio_5d
    FROM (SELECT day_no,
                 avg(ratio) OVER (ORDER BY day_no ROWS 4 PRECEDING) AS ratio_5d
          FROM mv_market_liquidity) a
    WHERE day_no >= 5
), normal AS (
    SELECT avg(ratio_5d) AS normal_ratio, count(*) AS n_windows FROM windows
), observed AS (
    SELECT event_label, count(*)::int AS events, avg(ratio_before) AS avg_ratio,
           count(*) FILTER (WHERE ratio_before < (SELECT normal_ratio FROM normal))::int AS events_below
    FROM pbi.liquidity_events
    GROUP BY event_label
), draws AS (                -- a repeatable random window: same input, same number
    SELECT o.event_label, sim,
           1 + (hashtextextended(o.event_label || ':' || sim || ':' || k, 42) & 2147483647)
               % n.n_windows AS window_no
    FROM observed o
    CROSS JOIN normal n
    CROSS JOIN generate_series(1, 10000) AS sim
    CROSS JOIN LATERAL generate_series(1, o.events) AS k
), luck AS (
    SELECT d.event_label, d.sim, avg(w.ratio_5d) AS sim_ratio
    FROM draws d
    JOIN windows w USING (window_no)
    GROUP BY d.event_label, d.sim
), tested AS (
    SELECT o.event_label, o.events, o.events_below, o.avg_ratio, n.normal_ratio,
           o.avg_ratio / n.normal_ratio - 1 AS change_pct,
           (1 + count(*) FILTER (WHERE abs(l.sim_ratio - n.normal_ratio)
                                    >= abs(o.avg_ratio - n.normal_ratio)))::float8 / 10001 AS p_value
    FROM observed o
    CROSS JOIN normal n
    JOIN luck l USING (event_label)
    GROUP BY o.event_label, o.events, o.events_below, o.avg_ratio, n.normal_ratio
)
SELECT CASE event_label WHEN 'Ramadan' THEN 1 WHEN 'Eid al-Fitr' THEN 2
                        WHEN 'Eid al-Adha' THEN 3 ELSE 4 END AS event_order,
       tested.*,
       least(1, p_value * 4)                                 AS p_corrected,  -- 4 tests at once (Bonferroni)
       CASE WHEN p_value * 4 >= 0.05 THEN 'Not proven'
            WHEN change_pct < 0      THEN 'Liquidity drops'
            ELSE 'Liquidity rises' END                       AS verdict
FROM tested;
ALTER TABLE pbi.liquidity_tests ADD PRIMARY KEY (event_label);

-- 3) Day by day around the event. Day 0 = first trading day on or after it.
DROP TABLE IF EXISTS pbi.liquidity_profile;
CREATE TABLE pbi.liquidity_profile AS
SELECT e.event_label, (l.day_no - z.day_zero)::int AS day_offset, avg(l.ratio)::float8 AS avg_ratio
FROM pbi.liquidity_events e
CROSS JOIN LATERAL (
    SELECT max(day_no) + 1 AS day_zero FROM mv_market_liquidity WHERE trade_date < e.event_date
) z
JOIN mv_market_liquidity l ON l.day_no BETWEEN z.day_zero - 10 AND z.day_zero + 9
GROUP BY 1, 2;

\echo '=== Result: does liquidity change before each event? ==='
SELECT event_label, events, events_below,
       round(avg_ratio::numeric, 2)        AS avg_ratio,
       round(normal_ratio::numeric, 2)     AS normal_ratio,
       round(100 * change_pct::numeric, 1) AS change_pct,
       round(p_value::numeric, 4)          AS p_value,
       round(p_corrected::numeric, 4)      AS p_corrected,
       verdict
FROM pbi.liquidity_tests
ORDER BY event_order;
