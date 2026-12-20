import pandas as pd
import yfinance as yf

# ticker -> (company name, sector)
TICKERS = {
    "COMI.CA": ("Commercial International Bank", "Banks"),
    "ADIB.CA": ("Abu Dhabi Islamic Bank Egypt", "Banks"),
    "HRHO.CA": ("EFG Holding", "Financial Services"),
    "FWRY.CA": ("Fawry", "Technology"),
    "ETEL.CA": ("Telecom Egypt", "Telecom"),
    "TMGH.CA": ("Talaat Moustafa Group", "Real Estate"),
    "PHDC.CA": ("Palm Hills", "Real Estate"),
    "OCDI.CA": ("SODIC", "Real Estate"),
    "EMFD.CA": ("Emaar Misr", "Real Estate"),
    "HELI.CA": ("Heliopolis Housing", "Real Estate"),
    "SWDY.CA": ("Elsewedy Electric", "Industrials"),
    "ORAS.CA": ("Orascom Construction", "Industrials"),
    "ABUK.CA": ("Abu Qir Fertilizers", "Basic Resources"),
    "MFPC.CA": ("Misr Fertilizers", "Basic Resources"),
    "ESRS.CA": ("Ezz Steel", "Basic Resources"),
    "EAST.CA": ("Eastern Company", "Food & Beverage"),
    "JUFO.CA": ("Juhayna", "Food & Beverage"),
    "AMOC.CA": ("Alexandria Mineral Oils", "Energy"),
    "CLHO.CA": ("Cleopatra Hospital", "Healthcare"),
    "ISPH.CA": ("Ibnsina Pharma", "Healthcare"),
    "CIRA.CA": ("CIRA Education", "Education"),
    "^CASE30": ("EGX30 Index", "Index"),
}

frames = []
for ticker in TICKERS:
    df = yf.download(ticker, start="2020-01-01", auto_adjust=False, progress=False)
    if df.empty:
        print(f"skip {ticker}: no data")
        continue
    # Flatten MultiIndex columns: ("Close", "COMI.CA") -> "close"
    df.columns = [c[0].lower().replace(" ", "_") for c in df.columns]
    df = df.reset_index()
    df["ticker"] = ticker
    frames.append(df)
    print(f"ok {ticker}: {len(df)} rows")

prices = pd.concat(frames)
prices = prices.rename(columns={"Date": "trade_date"})
prices = prices[["ticker", "trade_date", "open", "high", "low", "close", "adj_close", "volume"]]
prices = prices.dropna(subset=["close"])
prices.to_csv("data/prices.csv", index=False)

tickers = pd.DataFrame(
    [(t, name, sector) for t, (name, sector) in TICKERS.items()],
    columns=["ticker", "company_name", "sector"],
)
tickers.to_csv("data/tickers.csv", index=False)
print(f"saved {len(prices)} price rows, {len(tickers)} tickers")