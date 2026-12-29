-- SYNTHETIC EXPERIMENT. The result is invented, to show HOW we would decide.
-- Users: came to invest, viewed a product, never tried to deposit, never did a lesson.
-- Group A sees the app as it is. Group B sees a 2-minute lesson, then the deposit screen.
-- Metric: first investment within 7 days.

DROP TABLE IF EXISTS kyc.ab_test;
CREATE TABLE kyc.ab_test AS
WITH grouped AS (
    SELECT user_id,
           CASE WHEN kyc.rnd(user_id,'group') < 0.5 THEN 'A' ELSE 'B' END AS grp
    FROM kyc.journey
    WHERE had_7_days AND goal = 'invest' AND viewed
      AND NOT tried_deposit AND NOT did_lesson
)
SELECT user_id, grp,
       kyc.rnd(user_id,'ab') < CASE grp WHEN 'A' THEN 0.050 ELSE 0.065 END AS invested_7d
FROM grouped;

\echo '=== Result per group ==='
SELECT grp, count(*) AS users,
       count(*) FILTER (WHERE invested_7d)       AS invested,
       round(100.0 * avg(invested_7d::int), 2)   AS invested_pct
FROM kyc.ab_test
GROUP BY grp ORDER BY grp;

\echo '=== Is the difference real or luck? (two-proportion z-test) ==='
WITH s AS (
    SELECT count(*) FILTER (WHERE grp = 'A')::float8            AS n_a,
           count(*) FILTER (WHERE grp = 'B')::float8            AS n_b,
           avg(invested_7d::int) FILTER (WHERE grp = 'A')::float8 AS p_a,
           avg(invested_7d::int) FILTER (WHERE grp = 'B')::float8 AS p_b,
           avg(invested_7d::int)::float8                          AS p_all
    FROM kyc.ab_test
), z AS (
    SELECT *, (p_b - p_a) / sqrt(p_all * (1 - p_all) * (1/n_a + 1/n_b)) AS z,
           1.96 * sqrt(p_a*(1-p_a)/n_a + p_b*(1-p_b)/n_b)               AS margin
    FROM s
)
SELECT round((100 * (p_b - p_a))::numeric, 2)            AS diff_points,
       round((100 * (p_b - p_a - margin))::numeric, 2)   AS ci_low,
       round((100 * (p_b - p_a + margin))::numeric, 2)   AS ci_high,
       round(z::numeric, 2)                              AS z,
       erfc(abs(z) / sqrt(2))::numeric(10,6)             AS p_value   -- erfc needs Postgres 16
FROM z;
