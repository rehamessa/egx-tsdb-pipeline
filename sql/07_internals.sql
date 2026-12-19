-- Demo table to see pages, row ids, heap vs index
DROP TABLE IF EXISTS prices_demo;
CREATE TABLE prices_demo AS
SELECT g AS id, 'COMI.CA' AS ticker, (random()*100)::numeric(10,2) AS close
FROM generate_series(1, 100000) g;

-- Row id = (page, item inside page)
SELECT ctid, * FROM prices_demo LIMIT 5;

-- How many 8KB pages does the heap use?
SELECT pg_relation_size('prices_demo') / 8192 AS heap_pages;

-- No index: full heap scan, watch "Buffers" = pages read
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM prices_demo WHERE id = 99999;

-- Add index, then the same query
CREATE INDEX idx_prices_demo_id ON prices_demo(id);
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM prices_demo WHERE id = 99999;

CREATE INDEX idx_prices_demo_id ON prices_demo(id);
ANALYZE prices_demo;
EXPLAIN (ANALYZE, BUFFERS) SELECT * FROM prices_demo WHERE id = 99999;