import pandas as pd
from pathlib import Path

files = list(Path("data").glob("hvac_*.csv"))
latest = max(files, key=lambda f: f.stat().st_mtime)

df = pd.read_csv(latest)

df["dt"] = df["Time_s"].diff()

print("\nTemperature and humidity statistics")
print(df.describe())

print("\nHardware verification")
print("Total samples:", len(df))
print("Duration (s):", df["Time_s"].iloc[-1]
      - df["Time_s"].iloc[0])
print("Mean sampling interval:", df["dt"].mean())
print("Sampling jitter (std):", df["dt"].std())
print("Duplicate timestamps:", df["Time_s"].duplicated().sum())
print("Non-increasing intervals:", (df["dt"] <= 0).sum())
print("Missing values:", df.iloc[:, :3].isna().sum().sum())
print("Temperature std:", df["Temperature_C"].std())
print("Humidity std:", df["Humidity_RH"].std())