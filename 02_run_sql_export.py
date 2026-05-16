"""
GTIP — SQL Execution & Power BI Export
Runs all SQL analyses via DuckDB and exports CSVs for Power BI
"""

import duckdb
import pandas as pd
import os

DATA_DIR   = os.path.join(os.path.dirname(__file__), "..", "data")
SQL_FILE   = os.path.join(os.path.dirname(__file__), "..", "sql", "01_core_talent_analysis.sql")

con = duckdb.connect()

# ── Load tables ──────────────────────────────────────────────
print("Loading tables into DuckDB...")
tables = {
    "job_postings":            "job_postings.csv",
    "talent_flows":            "talent_flows.csv",
    "compensation_benchmarks": "compensation_benchmarks.csv",
    "hiring_funnel":           "hiring_funnel.csv",
    "skills_demand":           "skills_demand.csv",
}
for table, fname in tables.items():
    path = os.path.join(DATA_DIR, fname)
    con.execute(f"CREATE OR REPLACE TABLE {table} AS SELECT * FROM read_csv_auto('{path}')")
    count = con.execute(f"SELECT COUNT(*) FROM {table}").fetchone()[0]
    print(f"  ✅ {table}: {count:,} rows")

# ── Register all views from SQL file ─────────────────────────
print("\nRegistering SQL views...")
with open(SQL_FILE) as f:
    sql = f.read()

# Extract and run CREATE OR REPLACE VIEW statements
import re
view_stmts = re.findall(
    r'CREATE OR REPLACE VIEW\s+\w+\s+AS\s+(?:WITH\s+[\s\S]+?)?SELECT[\s\S]+?(?=CREATE OR REPLACE|--\s*────|$)',
    sql, re.IGNORECASE
)
# Simpler: just run section-by-section via line split
statements = [s.strip() for s in sql.split(';') if s.strip() and 'CREATE OR REPLACE VIEW' in s]
for stmt in statements:
    try:
        con.execute(stmt + ';')
        vname = re.search(r'VIEW\s+(\w+)', stmt).group(1)
        print(f"  ✅ {vname}")
    except Exception as e:
        print(f"  ❌ Error: {e}")

# ── Export views to CSV for Power BI ─────────────────────────
print("\nExporting Power BI datasets...")
exports = {
    "vw_net_talent_flow":           "export_net_talent_flow.csv",
    "vw_comp_competitiveness":      "export_comp_benchmarks.csv",
    "vw_time_to_fill_trends":       "export_ttf_trends.csv",
    "vw_source_channel_roi":        "export_source_roi.csv",
    "vw_funnel_dropoff":            "export_funnel.csv",
    "vw_skills_growth_trend":       "export_skills.csv",
    "vw_google_skills_gap":         "export_skills_gap.csv",
    "vw_executive_okr_scorecard":   "export_okr_scorecard.csv",
    "vw_google_attrition_destinations": "export_attrition.csv",
    "vw_departure_salary_premium":  "export_salary_premium.csv",
    "vw_competitive_talent_acquisition": "export_competitive_acquisition.csv",
}
for view, fname in exports.items():
    try:
        df = con.execute(f"SELECT * FROM {view}").df()
        out = os.path.join(DATA_DIR, fname)
        df.to_csv(out, index=False)
        print(f"  ✅ {fname}: {len(df):,} rows")
    except Exception as e:
        print(f"  ❌ {view}: {e}")

print("\n🎉 All Power BI datasets exported to /data/")
print("   Open Power BI Desktop → Get Data → Text/CSV → select each export_ file")
