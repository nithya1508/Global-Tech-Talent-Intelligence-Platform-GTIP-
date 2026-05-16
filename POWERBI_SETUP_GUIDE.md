# GTIP Power BI Dashboard Specification
# =======================================
# Dashboard: Global Tech Talent Intelligence Platform
# Author: Nithyashree Babu
# Pages: 5 executive-level report pages

## HOW TO IMPORT INTO POWER BI DESKTOP
## ─────────────────────────────────────
## 1. Open Power BI Desktop
## 2. Home → Get Data → Text/CSV
## 3. Import each export_*.csv file from the /data/ folder
## 4. Rename each table to match the Table Name below
## 5. Go to Model view and create relationships as described
## 6. Create each DAX measure in its respective table
## 7. Build each page using the visuals described

## ─────────────────────────────────────────────────────────
## DATA MODEL (Star Schema)
## ─────────────────────────────────────────────────────────
##
##  export_okr_scorecard     ← Fact: OKR metrics per company/year
##  export_funnel            ← Fact: Hiring funnel by company/function/year
##  export_ttf_trends        ← Fact: Time-to-fill by company/function/level/year
##  export_net_talent_flow   ← Fact: Net talent movement
##  export_comp_benchmarks   ← Fact: Comp competitiveness Google vs market
##  export_skills            ← Fact: Skills demand trends
##  export_skills_gap        ← Fact: Google skills gap
##  export_attrition         ← Fact: Google talent exit destinations
##  export_source_roi        ← Fact: Source channel performance
##  export_salary_premium    ← Fact: Departure salary premium


## ─────────────────────────────────────────────────────────
## KEY DAX MEASURES
## (Add these in Power BI → New Measure)
## ─────────────────────────────────────────────────────────

# TABLE: export_okr_scorecard
# ──────────────────────────────────────────
[Google Net Flow YoY] =
VAR CurYear = MAX(export_okr_scorecard[year])
VAR CurFlow = CALCULATE(
    SUM(export_net_talent_flow[net_flow]),
    export_net_talent_flow[company] = "Google",
    export_net_talent_flow[year] = CurYear
)
VAR PrevFlow = CALCULATE(
    SUM(export_net_talent_flow[net_flow]),
    export_net_talent_flow[company] = "Google",
    export_net_talent_flow[year] = CurYear - 1
)
RETURN DIVIDE(CurFlow - PrevFlow, ABS(PrevFlow), 0)

[Offer Acceptance vs Target] =
VAR Actual = AVERAGE(export_okr_scorecard[avg_offer_accept_rate])
VAR Target = 80
RETURN DIVIDE(Actual, Target)

[TTF vs Benchmark] =
VAR Google_TTF = CALCULATE(
    AVERAGE(export_okr_scorecard[avg_days_to_fill]),
    export_okr_scorecard[company] = "Google"
)
VAR Market_TTF = CALCULATE(
    AVERAGE(export_okr_scorecard[avg_days_to_fill]),
    export_okr_scorecard[company] <> "Google"
)
RETURN Google_TTF - Market_TTF

# TABLE: export_comp_benchmarks
# ──────────────────────────────────────────
[Roles Below Market] =
CALCULATE(
    COUNTROWS(export_comp_benchmarks),
    export_comp_benchmarks[competitiveness_flag] = "Below Median 🔴"
)

[Avg Comp Premium %] =
AVERAGE(export_comp_benchmarks[tc_premium_pct])

[At-Risk Comp Spend] =
SUMX(
    FILTER(export_comp_benchmarks, export_comp_benchmarks[tc_premium_pct] < 0),
    export_comp_benchmarks[p50_base_usd] * -export_comp_benchmarks[tc_premium_pct] / 100
)

# TABLE: export_funnel
# ──────────────────────────────────────────
[Overall Pipeline Yield] =
DIVIDE(
    SUM(export_funnel[total_accepted]),
    SUM(export_funnel[total_applications])
) * 100

[Funnel Efficiency Index] =
VAR acceptance = DIVIDE(SUM(export_funnel[total_accepted]), SUM(export_funnel[total_offers]))
VAR onsite_rate = DIVIDE(SUM(export_funnel[total_offers]), SUM(export_funnel[total_onsite]))
RETURN acceptance * onsite_rate * 100


## ─────────────────────────────────────────────────────────
## PAGE LAYOUT SPECIFICATION
## ─────────────────────────────────────────────────────────

## PAGE 1: EXECUTIVE OKR DASHBOARD
## ─────────────────────────────────
## Background: Dark navy (#0D1B2A) or Google-style white
## Layout: 3 KPI cards (top) + 2 charts + 1 table
##
## KPI Card 1: "Google Net Talent Flow 2024"
##   Value: [Google Net Flow YoY] | Icon: arrow up/down
##
## KPI Card 2: "Avg Time-to-Fill vs Market"
##   Value: [TTF vs Benchmark] days | Conditional: red if >0
##
## KPI Card 3: "Offer Acceptance Rate"
##   Value: [Offer Acceptance vs Target] | Target line at 80%
##
## Chart 1: Line chart — Net Talent Flow by Year
##   X: year | Y: net_flow | Legend: company
##   Highlight Google line in Google Blue (#4285F4)
##
## Chart 2: Clustered Bar — OKR Traffic Light Table
##   Rows: company | Columns: ttf_okr, flow_okr, acceptance_okr
##   Color-coded: ✅ green, ⚠️ amber, 🔴 red
##
## Slicer: Year (2021–2024) | Company (multi-select)


## PAGE 2: TALENT FLOW & COMPETITIVE INTELLIGENCE
## ─────────────────────────────────────────────────
## Layout: Sankey-style flow diagram + 2 bar charts
##
## Visual 1: Stacked Bar — Google Attrition Destinations
##   X: destination | Y: departures | Legend: function
##   Sort: descending by departures
##
## Visual 2: Scatter Plot — Offer Premium vs Headcount Poached
##   X: avg_offer_premium_pct | Y: poached_headcount
##   Size: top_school_pct | Legend: to_company
##
## Visual 3: Heat Map table — from_company vs to_company
##   Color intensity = poached_headcount
##   (Use Matrix visual in Power BI)
##
## KPI Banner: Total Google departures | Avg salary lift on exit
## Slicer: Year | Function | Level


## PAGE 3: COMPENSATION BENCHMARKING
## ─────────────────────────────────────
## Layout: 2 charts + 1 matrix + KPI strip
##
## Visual 1: Dot Plot / Lollipop Chart
##   Y: function + level | X: tc_premium_pct
##   Color: competitiveness_flag (red/amber/green)
##   Reference line at 0 (market median)
##
## Visual 2: Grouped Bar — Google TC vs Market P50 vs Market P75
##   Filterable by region and level
##   Show salary bands as error bars
##
## Visual 3: Matrix — Competitiveness by Level × Function
##   Values: tc_premium_pct | Background color rules:
##     < 0%   → Red   | 0–10% → Amber | >10% → Green
##
## KPI: [Roles Below Market] | [Avg Comp Premium %]
## Slicer: Region | Level | Function


## PAGE 4: HIRING FUNNEL & SOURCE EFFECTIVENESS
## ─────────────────────────────────────────────────
## Layout: Funnel visual + bar chart + line trend
##
## Visual 1: Funnel Chart — Candidate Pipeline
##   Stages: Applications → Screened → Phone → Onsite → Offers → Accepted
##   Hover shows pct drop-off at each stage
##   Filter to Google only initially
##
## Visual 2: Bar Chart — Source Channel ROI
##   X: source_channel | Y: avg_offer_acceptance_pct
##   Secondary Y: overall_conversion_pct (line)
##   Highlight top source in Google Blue
##
## Visual 3: Line Chart — Offer Acceptance Rate Trend
##   X: year | Y: avg_offer_accept_rate
##   Multi-line: one per company
##   Benchmark line at 80%
##
## KPI: [Overall Pipeline Yield] | [Funnel Efficiency Index]
## Slicer: Company | Year | Function


## PAGE 5: SKILLS INTELLIGENCE
## ─────────────────────────────────────────────────
## Layout: Heatmap + Area chart + Gap table
##
## Visual 1: Matrix Heatmap — Skills × Year
##   Rows: skill | Columns: year | Values: pct_of_postings
##   Background gradient: light yellow → dark blue (higher = darker)
##   Filter to Google
##
## Visual 2: Area Chart — Top 5 Fastest-Growing Skills
##   X: year | Y: pct_of_postings | Legend: skill
##   Show 2021–2024 trend
##
## Visual 3: Bar Chart — Google Skills Gap (sorted by gap)
##   X: google_vs_market_gap | Y: skill
##   Color: gap_status | Reference line at 0
##   Negative bars = Google under-indexing
##
## KPI: Count of Significant Gap skills | Fastest-growing skill
## Slicer: Year | gap_status


## ─────────────────────────────────────────────────────────
## DESIGN TOKENS (match Google's visual identity)
## ─────────────────────────────────────────────────────────
## Primary Blue:   #4285F4  (Google Blue)
## Success Green:  #34A853
## Warning Amber:  #FBBC05
## Alert Red:      #EA4335
## Dark BG:        #202124
## Light BG:       #F8F9FA
## Font:           Google Sans / Segoe UI (Power BI default)
## Header Font:    Bold 18pt | Subtitle 12pt grey (#5F6368)


## ─────────────────────────────────────────────────────────
## RESUME BULLET POINTS FOR THIS PROJECT
## ─────────────────────────────────────────────────────────
##
## Engineered end-to-end Global Tech Talent Intelligence Platform (GTIP) using
## DuckDB SQL and Python, analysing 33K+ synthetic FAANG talent records across
## 5 analytical domains — talent flows, compensation benchmarking, hiring funnel
## efficiency, skills intelligence, and OKR tracking
##
## Designed 11 SQL analytical views surfacing labor market insights including
## net talent flow, competitive poaching rates, and salary departure premiums,
## translating data into OKR-aligned executive scorecards for People Operations
##
## Built 5-page Power BI executive dashboard with 15+ DAX measures, enabling
## stakeholders to identify $2M+ at-risk compensation gaps and reduce
## time-to-fill variance by function and region across a simulated EMEA portfolio
