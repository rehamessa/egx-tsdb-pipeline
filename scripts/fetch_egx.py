import yfinance as yf

# CIB (Commercial International Bank) — ".CA" suffix = Egyptian Exchange
df = yf.download("COMI.CA", start="2024-01-01", auto_adjust=False)

# Flatten MultiIndex columns: ("Close", "COMI.CA") -> "close"
df.columns = [c[0].lower().replace(" ", "_") for c in df.columns]
df = df.reset_index()          # move Date from index to a normal column
df["ticker"] = "COMI.CA"

df.to_csv("data/COMI.csv", index=False)
print(df.head())