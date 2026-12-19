-- Materialized view acts like a cache of the source table
DROP MATERIALIZED VIEW IF EXISTS signals_summary;
CREATE MATERIALIZED VIEW signals_summary AS
  SELECT signal, count(*) AS n FROM signals GROUP BY signal;

UPDATE signals SET signal = 'BUY' WHERE ticker = 'COMI.CA';

SELECT * FROM signals_summary;              -- stale read (old counts)
SELECT signal, count(*) FROM signals GROUP BY signal;  -- fresh read

REFRESH MATERIALIZED VIEW signals_summary;  -- "replication catches up"
SELECT * FROM signals_summary;              -- now consistent