-- Power BI page: Traders & Apps.
-- Published totals only: nobody publishes trades per user. Every row has its source.
-- Checked against the sources on 2026-12-25.

CREATE SCHEMA IF NOT EXISTS pbi;

-- 1) Individuals against institutions, share of trading in listed stocks
DROP TABLE IF EXISTS pbi.trader_share;
CREATE TABLE pbi.trader_share (
    period_order  int  NOT NULL,
    period_label  text NOT NULL,
    investor_type text NOT NULL,
    share         float8 NOT NULL,
    source_url    text NOT NULL,
    PRIMARY KEY (period_label, investor_type)
);
INSERT INTO pbi.trader_share
SELECT o, p, t.investor_type, t.share,
       'https://enterpriseam.com/egypt/2026/09/21/inside-the-retail-wave-reshaping-egx/'
FROM (VALUES (1, 'Q1 2026', 0.689), (2, 'Q2 2026', 0.754), (3, 'Aug 2026', 0.805)) AS v(o, p, individuals)
CROSS JOIN LATERAL (VALUES ('Individuals', individuals),
                           ('Institutions', round((1 - individuals)::numeric, 3)::float8)) AS t(investor_type, share);

-- 2) Top 10 brokers, January to September 2026, bonds and block deals included.
--    EFG Hermes trades through two companies, so it appears twice (7.6% + 5.1%).
DROP TABLE IF EXISTS pbi.broker_share;
CREATE TABLE pbi.broker_share (
    broker_rank     int PRIMARY KEY,
    broker          text NOT NULL,
    traded_value_bn float8 NOT NULL,       -- billion EGP
    share           float8 NOT NULL,
    source_url      text NOT NULL
);
INSERT INTO pbi.broker_share
SELECT r, b, v, s, 'https://almalnews.com/2138770/ثاندر-تتصدر-شركات-السمسرة-بـ607-مليارات-جنيه/'
FROM (VALUES
    (1,  'Thndr',                    606.98, 0.165),
    (2,  'Hermes Securities',        279.20, 0.076),
    (3,  'Mubasher',                 223.32, 0.061),
    (4,  'EFG Hermes International', 189.68, 0.051),
    (5,  'Cairo Capital',            182.66, 0.050),
    (6,  'Ostoul',                   177.70, 0.048),
    (7,  'Beltone',                  177.17, 0.048),
    (8,  'Commercial Intl Brokerage', 171.77, 0.047),
    (9,  'Aspire',                   170.21, 0.046),
    (10, 'Al Ahly Pharos',           157.89, 0.043)
) AS t(r, b, v, s);

-- 3) Single facts for the table on the page
DROP TABLE IF EXISTS pbi.market_facts;
CREATE TABLE pbi.market_facts (
    fact_order int PRIMARY KEY,
    fact       text NOT NULL,
    figure     text NOT NULL,
    period     text NOT NULL,
    said_by    text NOT NULL,
    source_url text NOT NULL
);
INSERT INTO pbi.market_facts VALUES
    (1, 'Individuals'' share of stock trading', '72.7%', 'H1 2026', 'Enterprise, from EGX data',
        'https://enterpriseam.com/egypt/2026/09/21/inside-the-retail-wave-reshaping-egx/'),
    (2, 'New investors on the EGX', 'About 299,100', '2025', 'EGX',
        'https://m.mondovisione.com/news/egx-presents-2025-key-developments-2026115'),
    (3, 'New investors aged 18 to 45', '79%', '2025', 'EGX',
        'https://m.mondovisione.com/news/egx-presents-2025-key-developments-2026115'),
    (4, 'Thndr users who funded their account', 'About 1M of 5M', 'Sep 2026 article', 'Thndr CEO',
        'https://enterpriseam.com/egypt/2026/09/21/inside-the-retail-wave-reshaping-egx/'),
    (5, 'Thndr users investing for the first time', 'About 80%', 'Sep 2026 article', 'Thndr CEO',
        'https://enterpriseam.com/egypt/2026/09/21/inside-the-retail-wave-reshaping-egx/');

\echo '=== Result: individuals share by period, then brokers ==='
SELECT period_label, share FROM pbi.trader_share WHERE investor_type = 'Individuals' ORDER BY period_order;
SELECT broker_rank, broker, share FROM pbi.broker_share ORDER BY broker_rank;
