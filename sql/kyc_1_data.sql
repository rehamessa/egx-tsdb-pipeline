-- SYNTHETIC DATA. These users are invented by formulas below.
-- They are NOT real Wilzy users, and the rates are assumptions, not Wilzy numbers.
-- Everything lives in its own schema (kyc), so the market tables are not touched.

DROP SCHEMA IF EXISTS kyc CASCADE;
CREATE SCHEMA kyc;

-- A repeatable "random" number between 0 and 1 for a user.
-- Same user + same label = same number, so everybody gets the same results.
CREATE FUNCTION kyc.rnd(user_id int, label text) RETURNS float8
LANGUAGE sql IMMUTABLE AS $$
    SELECT (hashtextextended(label || user_id::text, 42) & 2147483647) / 2147483648.0
$$;

-- Table 1: one row per user who PASSED KYC
CREATE TABLE kyc.users AS
WITH base AS (
    SELECT id AS user_id,
           CASE WHEN kyc.rnd(id,'source') < 0.50 THEN 'paid_ad'
                WHEN kyc.rnd(id,'source') < 0.80 THEN 'organic'
                ELSE 'referral' END AS source,
           timestamp '2027-01-01' + kyc.rnd(id,'submit') * interval '88 days' AS kyc_submitted_at,
           -- 45% approved within 1 hour, 30% within a day, 25% wait 1 to 3 days
           CASE WHEN kyc.rnd(id,'wait') < 0.45 THEN 0.1 + kyc.rnd(id,'wait2') * 0.9
                WHEN kyc.rnd(id,'wait') < 0.75 THEN 1   + kyc.rnd(id,'wait2') * 23
                ELSE 24 + kyc.rnd(id,'wait2') * 48 END AS wait_hours
    FROM generate_series(1, 124090) AS id
)
SELECT user_id, source,
       -- the answer to an onboarding question: "why are you here?"
       CASE WHEN kyc.rnd(user_id,'goal') < CASE source WHEN 'paid_ad' THEN 0.45 ELSE 0.70 END
                 THEN 'invest'
            WHEN kyc.rnd(user_id,'goal') < 0.85 THEN 'track_money'
            ELSE 'learn' END AS goal,
       CASE WHEN kyc.rnd(user_id,'method') < 0.60 THEN 'instant_transfer'
            ELSE 'bank_transfer' END AS deposit_method,
       kyc_submitted_at,
       kyc_submitted_at + wait_hours * interval '1 hour' AS kyc_approved_at
FROM base;
ALTER TABLE kyc.users ADD PRIMARY KEY (user_id);

-- Table 2: what each user did after approval, one row per event
CREATE TABLE kyc.events (
    user_id    int  NOT NULL REFERENCES kyc.users,
    event_name text NOT NULL,
    event_time timestamp NOT NULL
);

-- Each step can happen only if the step before it happened.
-- p_... is the chance of passing that step.
INSERT INTO kyc.events
WITH chance AS (
    SELECT *,
        CASE WHEN kyc_approved_at - kyc_submitted_at <= interval '1 hour'  THEN 0.88
             WHEN kyc_approved_at - kyc_submitted_at <= interval '24 hours' THEN 0.78
             ELSE 0.50 END AS p_open,
        CASE goal WHEN 'invest' THEN 0.88 WHEN 'learn' THEN 0.55 ELSE 0.45 END AS p_view,
        kyc.rnd(user_id,'lesson') < CASE goal WHEN 'learn' THEN 0.60
                                             WHEN 'invest' THEN 0.35 ELSE 0.15 END AS lesson
    FROM kyc.users
), passed AS (
    SELECT *,
        kyc.rnd(user_id,'open') < p_open AS s1,
        kyc.rnd(user_id,'view') < p_view AS s2,
        kyc.rnd(user_id,'try')  < CASE goal WHEN 'invest' THEN 0.50 ELSE 0.30 END
                                  + CASE WHEN lesson THEN 0.18 ELSE 0 END AS s3,
        kyc.rnd(user_id,'pay')  < CASE deposit_method WHEN 'instant_transfer' THEN 0.93
                                                      ELSE 0.68 END AS s4,
        kyc.rnd(user_id,'order') < 0.90 AS s5,
        kyc.rnd(user_id,'exec')  < 0.97 AS s6,
        kyc_approved_at + kyc.rnd(user_id,'t1') * interval '2 days' AS t1
    FROM chance
), timed AS (
    SELECT *, t1 + interval '5 minutes' AS t2,
           t1 + interval '10 minutes' + kyc.rnd(user_id,'t3') * interval '2 days' AS t3
    FROM passed
)
SELECT user_id, e.event_name, e.event_time
FROM timed
CROSS JOIN LATERAL (VALUES
    ('app_opened',        t1,                         s1),
    ('lesson_completed',  t1 + interval '3 minutes',  s1 AND lesson),
    ('product_viewed',    t2,                         s1 AND s2),
    ('deposit_started',   t3,                         s1 AND s2 AND s3),
    ('deposit_failed',    t3 + interval '1 hour',     s1 AND s2 AND s3 AND NOT s4),
    ('deposit_succeeded', t3 + interval '1 hour',     s1 AND s2 AND s3 AND s4),
    ('order_placed',      t3 + interval '1 day',      s1 AND s2 AND s3 AND s4 AND s5),
    ('order_executed',    t3 + interval '26 hours',   s1 AND s2 AND s3 AND s4 AND s5 AND s6)
) AS e(event_name, event_time, happened)
WHERE e.happened
  AND e.event_time < timestamp '2027-04-01';     -- the day we "took" the data

-- One row per user: which steps did they reach?
CREATE TABLE kyc.journey AS
SELECT u.*,
       u.kyc_approved_at - u.kyc_submitted_at                  AS approval_wait,
       -- users approved less than 7 days ago have not had enough time yet
       u.kyc_approved_at < timestamp '2027-03-25'              AS had_7_days,
       coalesce(bool_or(event_name = 'app_opened'), false)        AS opened,
       coalesce(bool_or(event_name = 'lesson_completed'), false)  AS did_lesson,
       coalesce(bool_or(event_name = 'product_viewed'), false)    AS viewed,
       coalesce(bool_or(event_name = 'deposit_started'), false)   AS tried_deposit,
       coalesce(bool_or(event_name = 'deposit_succeeded'), false) AS deposited,
       coalesce(bool_or(event_name = 'order_placed'), false)      AS ordered,
       coalesce(bool_or(event_name = 'order_executed'), false)    AS invested
FROM kyc.users u
LEFT JOIN kyc.events e USING (user_id)
GROUP BY u.user_id;

ANALYZE kyc.users;
ANALYZE kyc.events;
ANALYZE kyc.journey;

SELECT count(*)                              AS passed_kyc,
       count(*) FILTER (WHERE invested)      AS invested,
       count(*) FILTER (WHERE NOT invested)  AS never_invested
FROM kyc.journey;
