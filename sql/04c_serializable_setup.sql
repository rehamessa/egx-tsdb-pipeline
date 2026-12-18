-- Demo table for serializable vs repeatable read
DROP TABLE IF EXISTS signals;
CREATE TABLE signals (ticker text PRIMARY KEY, signal text NOT NULL);
INSERT INTO signals VALUES
  ('COMI.CA','BUY'), ('ETEL.CA','BUY'),
  ('HRHO.CA','SELL'), ('TMGH.CA','SELL');
SELECT * FROM signals;