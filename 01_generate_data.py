"""
Global Tech Talent Intelligence Platform (GTIP)
Data Generation Script
Simulates labor market data across top tech companies (Google, Meta, Amazon, Microsoft, Apple)
Data mirrors what you'd find on Kaggle: job postings, talent flows, compensation benchmarks
"""

import pandas as pd
import numpy as np
import random
from datetime import datetime, timedelta
import os

random.seed(42)
np.random.seed(42)

# ── CONFIG ──────────────────────────────────────────────────────────────────
OUTPUT_DIR = os.path.join(os.path.dirname(__file__), "..", "data")
os.makedirs(OUTPUT_DIR, exist_ok=True)

COMPANIES      = ["Google", "Meta", "Amazon", "Microsoft", "Apple", "Netflix", "Salesforce", "Uber", "Airbnb", "Stripe"]
COMPETITOR_SET = ["Meta", "Amazon", "Microsoft", "Apple", "Netflix", "Salesforce", "Uber", "Airbnb", "Stripe"]
FUNCTIONS      = ["Engineering", "Data Science", "Product Management", "Sales", "Marketing",
                  "People Operations", "Finance", "Design", "Legal", "Operations"]
LEVELS         = ["IC3", "IC4", "IC5", "IC6", "IC7", "M1", "M2", "M3"]
LEVEL_WEIGHTS  = [0.20, 0.25, 0.22, 0.15, 0.05, 0.07, 0.04, 0.02]
REGIONS        = ["AMER", "EMEA", "APAC", "LATAM"]
REGION_WEIGHTS = [0.45, 0.28, 0.20, 0.07]
SKILLS_POOL    = ["Python", "SQL", "Java", "Scala", "Go", "R", "TensorFlow", "PyTorch",
                  "Tableau", "Power BI", "Spark", "Kubernetes", "React", "AWS", "GCP",
                  "dbt", "Airflow", "Looker", "BigQuery", "Snowflake"]
SOURCES        = ["LinkedIn", "Internal Referral", "University", "Agency", "Direct Apply", "Hackathon"]
DEGREE_TYPES   = ["BS", "MS", "MBA", "PhD", "Associate", "Bootcamp", "Self-taught"]

START_DATE = datetime(2020, 1, 1)
END_DATE   = datetime(2024, 12, 31)

def random_date(start=START_DATE, end=END_DATE):
    return start + timedelta(days=random.randint(0, (end - start).days))

def salary_for_level(level, region):
    base = {"IC3":95,"IC4":130,"IC5":175,"IC6":220,"IC7":290,"M1":200,"M2":250,"M3":310}
    multiplier = {"AMER":1.0,"EMEA":0.82,"APAC":0.70,"LATAM":0.55}
    b = base[level] * 1000
    m = multiplier[region]
    noise = np.random.normal(1.0, 0.08)
    return int(b * m * noise)

# ── TABLE 1: job_postings ────────────────────────────────────────────────────
print("Generating job_postings...")
N_JOBS = 12_000
job_records = []
for i in range(N_JOBS):
    company    = random.choice(COMPANIES)
    function   = random.choice(FUNCTIONS)
    level      = np.random.choice(LEVELS, p=LEVEL_WEIGHTS)
    region     = np.random.choice(REGIONS, p=REGION_WEIGHTS)
    posted     = random_date()
    days_open  = random.randint(5, 180)
    closed     = posted + timedelta(days=days_open)
    filled     = closed <= END_DATE and random.random() > 0.2
    skills_req = random.sample(SKILLS_POOL, k=random.randint(2, 6))
    job_records.append({
        "job_id":           f"JOB{i+1:05d}",
        "company":          company,
        "function":         function,
        "level":            level,
        "region":           region,
        "posted_date":      posted.strftime("%Y-%m-%d"),
        "closed_date":      closed.strftime("%Y-%m-%d") if filled else None,
        "days_to_fill":     days_open if filled else None,
        "is_filled":        int(filled),
        "salary_min_usd":   salary_for_level(level, region) - 10_000,
        "salary_max_usd":   salary_for_level(level, region) + 30_000,
        "required_skills":  "|".join(skills_req),
        "source_channel":   random.choice(SOURCES),
        "year":             posted.year,
        "quarter":          f"Q{((posted.month-1)//3)+1}",
    })

df_jobs = pd.DataFrame(job_records)
df_jobs.to_csv(f"{OUTPUT_DIR}/job_postings.csv", index=False)
print(f"  → {len(df_jobs):,} rows")

# ── TABLE 2: talent_flows ────────────────────────────────────────────────────
print("Generating talent_flows...")
N_FLOWS = 8_000
flow_records = []
for i in range(N_FLOWS):
    from_company = random.choice(COMPANIES)
    to_company   = random.choice([c for c in COMPANIES if c != from_company])
    function     = random.choice(FUNCTIONS)
    level        = np.random.choice(LEVELS, p=LEVEL_WEIGHTS)
    region       = np.random.choice(REGIONS, p=REGION_WEIGHTS)
    move_date    = random_date()
    tenure_yrs   = round(random.uniform(0.5, 8.0), 1)
    flow_records.append({
        "flow_id":          f"FL{i+1:05d}",
        "from_company":     from_company,
        "to_company":       to_company,
        "function":         function,
        "level":            level,
        "region":           region,
        "move_date":        move_date.strftime("%Y-%m-%d"),
        "tenure_at_from_yrs": tenure_yrs,
        "salary_change_pct": round(np.random.normal(12, 15), 1),
        "degree_type":      random.choice(DEGREE_TYPES),
        "top_school":       random.random() < 0.25,
        "year":             move_date.year,
    })

df_flows = pd.DataFrame(flow_records)
df_flows.to_csv(f"{OUTPUT_DIR}/talent_flows.csv", index=False)
print(f"  → {len(df_flows):,} rows")

# ── TABLE 3: compensation_benchmarks ────────────────────────────────────────
print("Generating compensation_benchmarks...")
comp_records = []
for company in COMPANIES:
    for function in FUNCTIONS:
        for level in LEVELS:
            for region in REGIONS:
                base = salary_for_level(level, region)
                comp_records.append({
                    "company":          company,
                    "function":         function,
                    "level":            level,
                    "region":           region,
                    "p25_base_usd":     int(base * 0.85),
                    "p50_base_usd":     base,
                    "p75_base_usd":     int(base * 1.18),
                    "p90_base_usd":     int(base * 1.35),
                    "avg_equity_usd":   int(base * random.uniform(0.2, 1.2)),
                    "avg_bonus_pct":    round(random.uniform(5, 25), 1),
                    "total_comp_usd":   int(base * random.uniform(1.3, 2.1)),
                    "sample_size":      random.randint(15, 500),
                    "survey_year":      random.choice([2022, 2023, 2024]),
                })

df_comp = pd.DataFrame(comp_records)
df_comp.to_csv(f"{OUTPUT_DIR}/compensation_benchmarks.csv", index=False)
print(f"  → {len(df_comp):,} rows")

# ── TABLE 4: hiring_funnel ───────────────────────────────────────────────────
print("Generating hiring_funnel...")
funnel_records = []
for i, row in df_jobs[df_jobs["is_filled"] == 1].iterrows():
    apps     = random.randint(30, 400)
    screened = int(apps * random.uniform(0.15, 0.40))
    phone    = int(screened * random.uniform(0.30, 0.60))
    onsite   = int(phone * random.uniform(0.30, 0.55))
    offers   = int(onsite * random.uniform(0.50, 0.85))
    accepted = int(offers * random.uniform(0.60, 0.95))
    funnel_records.append({
        "job_id":               row["job_id"],
        "company":              row["company"],
        "function":             row["function"],
        "level":                row["level"],
        "region":               row["region"],
        "year":                 row["year"],
        "quarter":              row["quarter"],
        "applications":         apps,
        "screened":             screened,
        "phone_interviews":     phone,
        "onsite_interviews":    onsite,
        "offers_extended":      offers,
        "offers_accepted":      accepted,
        "offer_acceptance_rate": round(accepted / offers * 100, 1) if offers > 0 else 0,
        "pipeline_yield_pct":   round(accepted / apps * 100, 2),
        "source_channel":       row["source_channel"],
    })

df_funnel = pd.DataFrame(funnel_records)
df_funnel.to_csv(f"{OUTPUT_DIR}/hiring_funnel.csv", index=False)
print(f"  → {len(df_funnel):,} rows")

# ── TABLE 5: skills_demand ───────────────────────────────────────────────────
print("Generating skills_demand...")
skill_records = []
for year in [2021, 2022, 2023, 2024]:
    for skill in SKILLS_POOL:
        for company in COMPANIES:
            postings_with_skill = df_jobs[
                (df_jobs["year"] == year) &
                (df_jobs["company"] == company) &
                (df_jobs["required_skills"].str.contains(skill))
            ].shape[0]
            total_postings = df_jobs[
                (df_jobs["year"] == year) & (df_jobs["company"] == company)
            ].shape[0]
            if total_postings == 0:
                continue
            skill_records.append({
                "year":              year,
                "company":          company,
                "skill":            skill,
                "posting_count":    postings_with_skill,
                "pct_of_postings":  round(postings_with_skill / total_postings * 100, 2),
                "yoy_growth_pct":   round(np.random.normal(8, 20), 1),
            })

df_skills = pd.DataFrame(skill_records)
df_skills.to_csv(f"{OUTPUT_DIR}/skills_demand.csv", index=False)
print(f"  → {len(df_skills):,} rows")

print("\n✅ All datasets generated successfully!")
print(f"   Output: {OUTPUT_DIR}/")
for f in os.listdir(OUTPUT_DIR):
    size = os.path.getsize(f"{OUTPUT_DIR}/{f}") // 1024
    print(f"   • {f}: {size} KB")
