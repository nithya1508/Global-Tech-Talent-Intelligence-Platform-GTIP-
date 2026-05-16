# 🌍 Global Tech Talent Intelligence Platform (GTIP)

![Python](https://img.shields.io/badge/Python-3.9+-blue?logo=python)
![SQL](https://img.shields.io/badge/SQL-DuckDB-orange?logo=duckdb)
![Power BI](https://img.shields.io/badge/Power%20BI-Dashboard-yellow?logo=powerbi)
![Domain](https://img.shields.io/badge/Domain-People%20Analytics-green)

> A full-stack labor market intelligence system surfacing competitive talent insights, compensation benchmarks, and hiring OKR scorecards — modelled on the work of Google's Analytical Talent team.

---

## 📌 Project Summary

GTIP ingests labor market data across 10 major tech companies and produces executive-ready insights across five analytical domains: talent flows, compensation benchmarking, hiring funnel efficiency, skills intelligence, and OKR tracking.

| JD Requirement | GTIP Delivers |
|---|---|
| Labor market analysis | `vw_net_talent_flow`, `vw_google_attrition_destinations` |
| Competitive intelligence | `vw_competitive_talent_acquisition`, `vw_comp_competitiveness` |
| OKR alignment | `vw_executive_okr_scorecard` (traffic-light scoring) |
| SQL + Python | DuckDB SQL + Python pipeline |
| Power BI dashboards | 5-page executive dashboard |

---

## 📂 Project Structure

```
GTIP/
├── data/                            # Raw datasets (exports generated on run)
│   ├── job_postings.csv             # 12,000 FAANG job postings 2020–2024
│   ├── talent_flows.csv             # 8,000 inter-company talent movements
│   ├── compensation_benchmarks.csv  # Pay bands by level / function / region
│   ├── hiring_funnel.csv            # Candidate pipeline per role
│   └── skills_demand.csv            # Skill frequency in job postings
├── sql/
│   └── 01_core_talent_analysis.sql  # 11 analytical SQL views
├── python/
│   ├── 01_generate_data.py          # Synthetic dataset generation
│   └── 02_run_sql_export.py         # DuckDB runner → Power BI CSV exports
├── powerbi/
│   └── POWERBI_SETUP_GUIDE.md       # 5-page dashboard spec + DAX measures
├── requirements.txt
└── README.md
```

---

## 🚀 Quick Start

```bash
git clone https://github.com/YOUR_USERNAME/GTIP.git
cd GTIP
pip install -r requirements.txt
python python/01_generate_data.py
python python/02_run_sql_export.py
```

Then open Power BI Desktop → `Get Data → Text/CSV` → import each `data/export_*.csv` file.

---

## 🔍 SQL Views Reference

| View | Insight |
|---|---|
| `vw_net_talent_flow` | Inflow vs outflow per company per year |
| `vw_google_attrition_destinations` | Where Google talent goes + salary lift received |
| `vw_competitive_talent_acquisition` | Which firms are most effective at poaching |
| `vw_comp_competitiveness` | Google TC vs market P50/P75 — flags below-median roles |
| `vw_departure_salary_premium` | Avg % pay increase departing Googlers receive |
| `vw_time_to_fill_trends` | TTF by function / level / quarter |
| `vw_source_channel_roi` | Offer acceptance rate and yield by source channel |
| `vw_funnel_dropoff` | Stage-by-stage candidate drop-off analysis |
| `vw_skills_growth_trend` | Fastest-growing skills 2021–2024 |
| `vw_google_skills_gap` | Google vs market skill indexing |
| `vw_executive_okr_scorecard` | ✅⚠️🔴 OKR traffic light per company / year |

---

## 💡 Key Findings

- **Retention risk:** IC5–IC6 departures receive an average **+14% salary lift** from competitors, highest in EMEA
- **Comp gaps:** 18 role/level/region combinations show Google total comp **below market median**
- **Source efficiency:** Internal Referrals yield **84% offer acceptance** vs 61% for Direct Applications
- **Skills signal:** `dbt` and `Airflow` show 3-year demand growth of +15pp — Google under-indexes vs market

---

## 🔄 Swap in Real Kaggle Data

- [LinkedIn Job Postings 2023–2024](https://www.kaggle.com/datasets/arshkon/linkedin-job-postings)
- [Data Science Salaries 2024](https://www.kaggle.com/datasets/murilozangari/jobs-and-salaries-in-data-field-2024)
- [Tech Layoffs Dataset](https://www.kaggle.com/datasets/swaptr/layoffs-2022)

---

## 🛠️ Tech Stack

`Python` · `DuckDB` · `SQL` · `Power BI` · `DAX` · `Pandas` · `NumPy`

*Built as a portfolio project demonstrating Google Analytical Talent team capabilities.*
