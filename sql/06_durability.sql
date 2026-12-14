-- Durability settings: both should be "on"
SHOW fsync;               -- force real disk writes, bypass the OS cache
SHOW synchronous_commit;  -- COMMIT waits until the WAL is flushed

-- Commit one new row
BEGIN;
INSERT INTO daily_prices VALUES ('COMI.CA', '2024-01-04', 75.10);
COMMIT;

-- Current position in the write-ahead log
SELECT pg_current_wal_lsn() AS wal_position;
SELECT count(*) AS rows_before_crash FROM daily_prices;  -- expect 2