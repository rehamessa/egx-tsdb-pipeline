-- Calendar of events that may change trading behavior on the EGX.
-- event_date = first day of the event. For quarter_end it is the first day
-- of the NEXT quarter, so "before event_date" always means "before the event".

DROP VIEW IF EXISTS v_liquidity_before_events;   -- it depends on this table
DROP TABLE IF EXISTS calendar_events;

CREATE TABLE calendar_events (
    event_type  text NOT NULL CHECK (event_type IN ('ramadan', 'eid_fitr', 'eid_adha', 'quarter_end')),
    event_date  date NOT NULL,
    PRIMARY KEY (event_type, event_date)
);

INSERT INTO calendar_events (event_type, event_date) VALUES
    ('ramadan',  '2020-04-24'), ('eid_fitr', '2020-05-24'), ('eid_adha', '2020-07-31'),
    ('ramadan',  '2021-04-13'), ('eid_fitr', '2021-05-13'), ('eid_adha', '2021-07-20'),
    ('ramadan',  '2022-04-02'), ('eid_fitr', '2022-05-02'), ('eid_adha', '2022-07-09'),
    ('ramadan',  '2023-03-23'), ('eid_fitr', '2023-04-21'), ('eid_adha', '2023-06-28'),
    ('ramadan',  '2024-03-11'), ('eid_fitr', '2024-04-10'), ('eid_adha', '2024-06-16'),
    ('ramadan',  '2025-03-01'), ('eid_fitr', '2025-03-31'), ('eid_adha', '2025-06-06'),
    ('ramadan',  '2026-02-19'), ('eid_fitr', '2026-03-20'), ('eid_adha', '2026-05-27');

-- Quarter ends are regular, so generate them: 2020-04-01, 2020-07-01, ... 2026-10-01
INSERT INTO calendar_events (event_type, event_date)
SELECT 'quarter_end', d::date
FROM generate_series('2020-04-01'::date, '2026-10-01'::date, interval '3 months') AS d;

SELECT event_type, count(*) AS events, min(event_date), max(event_date)
FROM calendar_events
GROUP BY event_type
ORDER BY event_type;
