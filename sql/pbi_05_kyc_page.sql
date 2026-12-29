-- Power BI page: KYC Funnel. SIMULATED DATA, not Wilzy users.
-- Run after the three files in sql/kyc-interview.

CREATE SCHEMA IF NOT EXISTS pbi;

-- 1) One row per user, with the last step they reached
DROP TABLE IF EXISTS pbi.kyc_users;
CREATE TABLE pbi.kyc_users AS
SELECT user_id,
       CASE source WHEN 'paid_ad' THEN 'Paid ad' WHEN 'organic' THEN 'Organic'
                   ELSE 'Referral' END                          AS source,
       CASE goal WHEN 'invest' THEN 'Invest' WHEN 'learn' THEN 'Learn'
                 ELSE 'Track money' END                         AS goal,
       CASE deposit_method WHEN 'bank_transfer' THEN 'Bank transfer'
                           ELSE 'Instant transfer' END          AS deposit_method,
       CASE WHEN approval_wait <= interval '1 hour'   THEN '1. Up to 1 hour'
            WHEN approval_wait <= interval '24 hours' THEN '2. 1 to 24 hours'
            ELSE '3. More than a day' END                       AS approval_wait,
       CASE WHEN did_lesson THEN 'Did a lesson' ELSE 'No lesson' END AS lesson,
       had_7_days,
       1 + opened::int + viewed::int + tried_deposit::int
         + deposited::int + ordered::int + invested::int        AS step_reached
FROM kyc.journey;
ALTER TABLE pbi.kyc_users ADD PRIMARY KEY (user_id);

-- 2) Names of the steps
DROP TABLE IF EXISTS pbi.kyc_steps;
CREATE TABLE pbi.kyc_steps (step_no int PRIMARY KEY, step text NOT NULL);
INSERT INTO pbi.kyc_steps VALUES
    (1, 'KYC approved'), (2, 'Opened app'), (3, 'Viewed a product'), (4, 'Tried to deposit'),
    (5, 'Deposit succeeded'), (6, 'Placed an order'), (7, 'Invested');

-- 3) What to fix first: extra investors if the weak group matched the strong one
DROP TABLE IF EXISTS pbi.kyc_fixes;
CREATE TABLE pbi.kyc_fixes AS
WITH j AS (SELECT * FROM kyc.journey WHERE had_7_days),
fixes AS (
    SELECT 'Approve every KYC within 1 hour' AS fix,
           count(*) FILTER (WHERE approval_wait > interval '1 hour') AS weak_group,
           avg(opened::int) FILTER (WHERE approval_wait <= interval '1 hour')
             - avg(opened::int) FILTER (WHERE approval_wait > interval '1 hour') AS gap,
           (SELECT avg(invested::int) FROM j WHERE opened) AS finish_later
    FROM j
    UNION ALL
    SELECT 'Short lesson before first deposit',
           count(*) FILTER (WHERE NOT did_lesson),
           avg(tried_deposit::int) FILTER (WHERE did_lesson)
             - avg(tried_deposit::int) FILTER (WHERE NOT did_lesson),
           (SELECT avg(invested::int) FROM j WHERE tried_deposit)
    FROM j WHERE viewed AND goal = 'invest'
    UNION ALL
    SELECT 'Fix bank transfer failures',
           count(*) FILTER (WHERE deposit_method = 'bank_transfer'),
           avg(deposited::int) FILTER (WHERE deposit_method = 'instant_transfer')
             - avg(deposited::int) FILTER (WHERE deposit_method = 'bank_transfer'),
           (SELECT avg(invested::int) FROM j WHERE deposited)
    FROM j WHERE tried_deposit
)
SELECT fix, weak_group::int AS weak_group, gap::float8 AS gap,
       round(weak_group * gap * finish_later)::int AS extra_investors
FROM fixes;

-- 4) A/B test of the short lesson
DROP TABLE IF EXISTS pbi.kyc_ab_test;
CREATE TABLE pbi.kyc_ab_test AS
WITH s AS (
    SELECT grp, count(*)::float8 AS n, avg(invested_7d::int)::float8 AS p,
           sum(count(*) FILTER (WHERE invested_7d)) OVER () / sum(count(*)) OVER () AS p_all,
           sum(1.0 / count(*)) OVER ()                                              AS inv_n
    FROM kyc.ab_test
    GROUP BY grp
)
SELECT CASE grp WHEN 'A' THEN 'A: app as it is' ELSE 'B: 2-minute lesson' END AS test_group,
       n::int AS users, p AS invested_rate,
       erfc(abs(max(p) OVER () - min(p) OVER ())
            / sqrt((p_all * (1 - p_all) * inv_n)::float8) / sqrt(2)) AS p_value
FROM s;

\echo '=== Result: the funnel (users who had at least 7 days) ==='
SELECT s.step_no, s.step, count(*) AS users
FROM pbi.kyc_steps s
JOIN pbi.kyc_users u ON u.step_reached >= s.step_no AND u.had_7_days
GROUP BY s.step_no, s.step
ORDER BY s.step_no;
