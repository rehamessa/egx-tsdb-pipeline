# EGX Power BI Dashboard

A six-page Power BI report about the Egyptian stock market. It covers 20 stocks from 2020 to 2026, how trading changes around holidays, who is trading, and where new app users drop out before their first investment.

The data goes from Yahoo Finance into PostgreSQL. SQL does the cleaning and the statistical tests, and Power BI shows the result.

**Independent portfolio project. Not affiliated with or endorsed by Wilzy. Built on public data.** The KYC Funnel page is the exception: its users are simulated. Nothing here is investment advice.

## What I found

- **The market return is +518.7% since 2020.** This is the average of the 20 stocks with equal weight, in Egyptian pounds. It is not the EGX30, and it is not adjusted for inflation.
- **Trading slows down before quarter close.** Traded value in the last five sessions is 13.9% below normal, with a corrected p-value of 0.032. It is the only event I tested that passed.
- **The Eid al-Fitr drop looks bigger but is not proven.** It is 21.9% below normal, but there are only seven Eids in the data and the corrected p-value is 0.13.
- **Individuals made 80.5% of trading in August 2026**, up from 68.9% in the first quarter.

## The pages

### 1. Market Overview

How the 20 stocks moved together, which sectors led, and which stocks took most of the trading on the last day.

![Market Overview page](PBI/Assets/MarketOverview.png)

### 2. Stock Deep-Dive

One stock at a time: closing price with its 50-day average, daily candles, volume, average return by month, and where the price sits in its 52-week range. The image shows Commercial International Bank (COMI).

![Stock Deep-Dive page](PBI/Assets/StockDeep-Dive.png)

### 3. Liquidity

Traded value in the five sessions before Ramadan, Eid al-Fitr, Eid al-Adha and quarter close, compared with normal days. Ramadan looks higher than normal mainly because of one year, 2024.

![Liquidity page](PBI/Assets/Liquidity.png)

### 4. KYC Funnel (simulated data)

This page asks a product question: why would someone pass the identity check (KYC) and never invest?

The users are generated with SQL, so the rates are assumptions, not numbers from Wilzy or any other app. The page shows how I would study the problem. It does not prove anything about real users.

There are about 124,000 simulated users, and 100,000 of them never invested. The funnel only follows the 116,093 who had at least seven days in the app, so that new users are not counted as lost too early. Of those, 22,968 invested, which is the 19.8% on the page. The largest loss is between viewing a product and trying to deposit.

![KYC Funnel page](PBI/Assets/KYCFunnel.png)

### 5. Risk & Sectors

Return against volatility for each stock in 2026, the largest falls from a peak, and sector returns by month.

![Risk and Sectors page](PBI/Assets/RiskSectors.png)

### 6. Traders & Apps

Individuals against institutions, and the ten largest brokers. Thndr had 16.5% of trading from January to September 2026. EFG Hermes appears twice because it trades through two companies.

These are published totals. There is no data about any single trader.

![Traders and Apps page](PBI/Assets/TradersApps.png)

## Choices that affect the numbers

**Splits and bonus shares.** Yahoo had not adjusted some of them, so a stock could seem to lose 70% in one day. The daily limit on the EGX is 20%, so I treated any move above 25% as a data problem. That day gets no return, and older prices are scaled to match. This moved the market return from 394.7% to 518.7%. The HELI and MFPC cases match news reports about bonus shares. The others are inferred from the size of the move.

**Days without trading.** If a stock had no volume and its price did not move, the return is empty, not 0%. ORAS had almost no real trading in this data, so it is left out of the risk charts.

**The liquidity test.** I compared the five sessions before each event with 10,000 sets of random five-day windows. I tested four events, so I multiplied each p-value by four (Bonferroni correction).

## Limits

- Twenty stocks are not the whole market.
- Yahoo Finance is not an official EGX source, and its data has gaps.
- Ramadan and the Eids happen once a year, so each has only seven examples.
- The figures for individuals and brokers cover different periods. The broker figures also include bonds and block deals.

## What is in the repo

- `scripts/fetch_egx.py` downloads prices from Yahoo Finance.
- `sql/` holds the cleaning, the liquidity test and the simulated KYC users.
- `docker-compose.yml` starts PostgreSQL on port 5433.
- `PBI/egx-dashboard-bpi.pbip` is the report. Open it with Power BI Desktop. It also uses the Deneb and HTML Content visuals.

Refreshing the report needs the local database running with the data loaded.

## Sources

| Data | Source |
|---|---|
| Prices and volumes | Yahoo Finance |
| Individuals and institutions, Thndr user figures (from its CEO) | [Enterprise, September 2026](https://enterpriseam.com/egypt/2026/09/21/inside-the-retail-wave-reshaping-egx/) |
| New investors in 2025 | [EGX, published by Mondo Visione](https://m.mondovisione.com/news/egx-presents-2025-key-developments-2026115) |
| Broker shares | [Al Mal](https://almalnews.com/2138770/ثاندر-تتصدر-شركات-السمسرة-بـ607-مليارات-جنيه/) |
| HELI and MFPC bonus shares | Al Borsa News |
| KYC users | Simulated with SQL |
