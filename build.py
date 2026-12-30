"""Reads the APRA workbook, runs the SQL files in order, writes the CSV files that Power BI loads."""
import glob, sys
import duckdb, pandas as pd
src = sys.argv[1] if len(sys.argv) > 1 else "raw/apra_back_series_oct_2026.xlsx"
raw = pd.read_excel(src, sheet_name="Table 1", header=1).iloc[:, :30]
names = pd.read_csv("data/bank_short_names.csv")
con = duckdb.connect()
con.register("raw_apra", raw); con.register("bank_short_names", names)
for t in ["loan_sales", "known_events"]:
    con.register(t, pd.read_csv(f"data/{t}.csv"))
for f in sorted(glob.glob("sql/*.sql")):
    con.execute(open(f).read()); print("ran", f)
for t in ["dim_bank", "dim_date", "fact_bank_month", "fact_loan_sales", "dq_checks", "big_jumps"]:
    order = {"dim_date": "date", "fact_bank_month": "month_end, bank_key", "dq_checks": "check_id", "big_jumps": "month_end DESC", "fact_loan_sales": "month_end"}.get(t, "bank_key")
    con.execute(f"COPY (SELECT * FROM {t} ORDER BY {order}) TO 'data/{t}.csv' (HEADER, DATEFORMAT '%Y-%m-%d')")
    print(t, con.execute(f"SELECT COUNT(*) FROM {t}").fetchone()[0])
for v in ["kpi_market_month", "kpi_bank_month", "kpi_concentration"]:
    con.execute(f"COPY (SELECT * FROM {v} ORDER BY ALL) TO 'data/{v}.csv' (HEADER, DATEFORMAT '%Y-%m-%d')")
