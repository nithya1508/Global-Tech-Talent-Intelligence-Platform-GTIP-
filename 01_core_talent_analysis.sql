-- ============================================================
-- GLOBAL TECH TALENT INTELLIGENCE PLATFORM (GTIP)
-- Core SQL Analysis | Nithyashree Babu
-- ============================================================
-- Purpose : Surface labor market intelligence for executive
--           decision-making in Google's People Operations
-- Engine  : DuckDB (runs locally) / compatible with BigQuery
-- ============================================================


-- ────────────────────────────────────────────────────────────
-- SECTION 1: DATA INGESTION (DuckDB syntax)
-- ────────────────────────────────────────────────────────────

CREATE OR REPLACE TABLE job_postings         AS SELECT * FROM read_csv_auto('../data/job_postings.csv');
CREATE OR REPLACE TABLE talent_flows         AS SELECT * FROM read_csv_auto('../data/talent_flows.csv');
CREATE OR REPLACE TABLE compensation_benchmarks AS SELECT * FROM read_csv_auto('../data/compensation_benchmarks.csv');
CREATE OR REPLACE TABLE hiring_funnel        AS SELECT * FROM read_csv_auto('../data/hiring_funnel.csv');
CREATE OR REPLACE TABLE skills_demand        AS SELECT * FROM read_csv_auto('../data/skills_demand.csv');


-- ────────────────────────────────────────────────────────────
-- SECTION 2: TALENT SUPPLY ANALYSIS
-- How fast is Google losing talent to competitors?
-- ────────────────────────────────────────────────────────────

-- 2a. Net Talent Flow (Inflow - Outflow) per company per year
CREATE OR REPLACE VIEW vw_net_talent_flow AS
WITH inflow AS (
    SELECT to_company   AS company, year, COUNT(*) AS hires_from_competitors
    FROM talent_flows
    WHERE from_company != to_company
    GROUP BY 1, 2
),
outflow AS (
    SELECT from_company AS company, year, COUNT(*) AS departures_to_competitors
    FROM talent_flows
    WHERE from_company != to_company
    GROUP BY 1, 2
)
SELECT
    COALESCE(i.company, o.company)          AS company,
    COALESCE(i.year, o.year)                AS year,
    COALESCE(i.hires_from_competitors, 0)   AS inflow,
    COALESCE(o.departures_to_competitors,0) AS outflow,
    COALESCE(i.hires_from_competitors, 0)
        - COALESCE(o.departures_to_competitors, 0) AS net_flow,
    ROUND(100.0 * COALESCE(i.hires_from_competitors,0)
        / NULLIF(COALESCE(o.departures_to_competitors,0),0), 1) AS inflow_outflow_ratio
FROM inflow i
FULL OUTER JOIN outflow o
    ON i.company = o.company AND i.year = o.year
ORDER BY company, year;


-- 2b. Top talent destinations — where does Google talent go?
CREATE OR REPLACE VIEW vw_google_attrition_destinations AS
SELECT
    to_company                              AS destination,
    function,
    level,
    COUNT(*)                                AS departures,
    ROUND(AVG(salary_change_pct), 1)        AS avg_salary_lift_pct,
    ROUND(AVG(tenure_at_from_yrs), 1)       AS avg_tenure_before_leaving,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (PARTITION BY function), 1) AS pct_of_function_exits
FROM talent_flows
WHERE from_company = 'Google'
GROUP BY 1, 2, 3
ORDER BY departures DESC;


-- 2c. Talent acquisition rate — which companies are best at
--     poaching from competitors?
CREATE OR REPLACE VIEW vw_competitive_talent_acquisition AS
SELECT
    to_company,
    from_company,
    COUNT(*)                                AS poached_headcount,
    ROUND(AVG(salary_change_pct), 1)        AS avg_offer_premium_pct,
    COUNT(*) FILTER (WHERE top_school)      AS top_school_hires,
    ROUND(100.0 * COUNT(*) FILTER (WHERE top_school) / COUNT(*), 1) AS top_school_pct
FROM talent_flows
GROUP BY 1, 2
ORDER BY poached_headcount DESC;


-- ────────────────────────────────────────────────────────────
-- SECTION 3: COMPENSATION BENCHMARKING
-- Is Google's comp competitive enough to retain talent?
-- ────────────────────────────────────────────────────────────

-- 3a. Google vs. FAANG median total comp by level and function
CREATE OR REPLACE VIEW vw_comp_competitiveness AS
WITH google_comp AS (
    SELECT function, level, region,
           p50_base_usd   AS google_p50_base,
           total_comp_usd AS google_tc
    FROM compensation_benchmarks
    WHERE company = 'Google'
),
market_comp AS (
    SELECT function, level, region,
           ROUND(AVG(p50_base_usd), 0)   AS market_p50_base,
           ROUND(AVG(total_comp_usd), 0) AS market_tc,
           ROUND(PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY total_comp_usd), 0) AS market_p75_tc
    FROM compensation_benchmarks
    WHERE company != 'Google'
    GROUP BY 1, 2, 3
)
SELECT
    g.function, g.level, g.region,
    g.google_p50_base,
    m.market_p50_base,
    g.google_tc,
    m.market_tc,
    m.market_p75_tc,
    ROUND(100.0 * (g.google_tc - m.market_tc) / NULLIF(m.market_tc, 0), 1) AS tc_premium_pct,
    CASE
        WHEN g.google_tc >= m.market_p75_tc THEN 'Above P75 ✅'
        WHEN g.google_tc >= m.market_tc     THEN 'Above Median ⚠️'
        ELSE                                     'Below Median 🔴'
    END AS competitiveness_flag
FROM google_comp g
JOIN market_comp m USING (function, level, region)
ORDER BY tc_premium_pct ASC; -- surfaces at-risk roles first


-- 3b. Salary lift analysis — how much premium do departing Googlers get?
CREATE OR REPLACE VIEW vw_departure_salary_premium AS
SELECT
    function,
    level,
    region,
    COUNT(*)                                    AS departures,
    ROUND(AVG(salary_change_pct), 1)            AS avg_pct_increase_on_exit,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
        (ORDER BY salary_change_pct), 1)        AS median_pct_increase,
    ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP
        (ORDER BY salary_change_pct), 1)        AS p90_pct_increase,
    COUNT(*) FILTER (WHERE salary_change_pct > 20) AS high_premium_exits
FROM talent_flows
WHERE from_company = 'Google'
GROUP BY 1, 2, 3
HAVING COUNT(*) >= 5
ORDER BY avg_pct_increase_on_exit DESC;


-- ────────────────────────────────────────────────────────────
-- SECTION 4: HIRING EFFICIENCY & PIPELINE QUALITY
-- Are we hiring fast enough and from the right sources?
-- ────────────────────────────────────────────────────────────

-- 4a. Time-to-fill trend by function and level
CREATE OR REPLACE VIEW vw_time_to_fill_trends AS
SELECT
    company,
    function,
    level,
    year,
    quarter,
    COUNT(*)                                    AS roles_filled,
    ROUND(AVG(days_to_fill), 1)                 AS avg_days_to_fill,
    ROUND(PERCENTILE_CONT(0.5) WITHIN GROUP
        (ORDER BY days_to_fill), 1)             AS median_days_to_fill,
    ROUND(PERCENTILE_CONT(0.9) WITHIN GROUP
        (ORDER BY days_to_fill), 1)             AS p90_days_to_fill,
    MIN(days_to_fill)                           AS fastest_fill,
    MAX(days_to_fill)                           AS slowest_fill
FROM job_postings
WHERE is_filled = 1
GROUP BY 1, 2, 3, 4, 5
ORDER BY company, year, avg_days_to_fill DESC;


-- 4b. Source channel effectiveness — which channel yields best hires?
CREATE OR REPLACE VIEW vw_source_channel_roi AS
SELECT
    company,
    source_channel,
    COUNT(*)                                    AS total_hires,
    ROUND(AVG(offer_acceptance_rate), 1)        AS avg_offer_acceptance_pct,
    ROUND(AVG(pipeline_yield_pct), 2)           AS avg_pipeline_yield_pct,
    ROUND(AVG(applications), 0)                 AS avg_applicants_per_role,
    ROUND(100.0 * SUM(offers_accepted) /
        NULLIF(SUM(applications), 0), 2)        AS overall_conversion_pct,
    RANK() OVER (PARTITION BY company
        ORDER BY AVG(offer_acceptance_rate) DESC) AS source_rank
FROM hiring_funnel
GROUP BY 1, 2
ORDER BY company, avg_offer_acceptance_pct DESC;


-- 4c. Funnel drop-off analysis — where do we lose candidates?
CREATE OR REPLACE VIEW vw_funnel_dropoff AS
SELECT
    company,
    function,
    year,
    SUM(applications)                           AS total_applications,
    SUM(screened)                               AS total_screened,
    SUM(phone_interviews)                       AS total_phone,
    SUM(onsite_interviews)                      AS total_onsite,
    SUM(offers_extended)                        AS total_offers,
    SUM(offers_accepted)                        AS total_accepted,
    ROUND(100.0 * SUM(screened) / NULLIF(SUM(applications),0), 1)       AS app_to_screen_pct,
    ROUND(100.0 * SUM(phone_interviews) / NULLIF(SUM(screened),0), 1)   AS screen_to_phone_pct,
    ROUND(100.0 * SUM(onsite_interviews) / NULLIF(SUM(phone_interviews),0), 1) AS phone_to_onsite_pct,
    ROUND(100.0 * SUM(offers_extended) / NULLIF(SUM(onsite_interviews),0), 1)  AS onsite_to_offer_pct,
    ROUND(100.0 * SUM(offers_accepted) / NULLIF(SUM(offers_extended),0), 1)    AS offer_acceptance_pct,
    ROUND(100.0 * SUM(offers_accepted) / NULLIF(SUM(applications),0), 2)       AS end_to_end_yield_pct
FROM hiring_funnel
GROUP BY 1, 2, 3
ORDER BY company, year;


-- ────────────────────────────────────────────────────────────
-- SECTION 5: SKILLS INTELLIGENCE
-- What skills are rising? Where is Google falling behind?
-- ────────────────────────────────────────────────────────────

-- 5a. Fastest-growing skills across all companies (2021-2024)
CREATE OR REPLACE VIEW vw_skills_growth_trend AS
SELECT
    skill,
    company,
    MAX(CASE WHEN year = 2021 THEN pct_of_postings END) AS pct_2021,
    MAX(CASE WHEN year = 2022 THEN pct_of_postings END) AS pct_2022,
    MAX(CASE WHEN year = 2023 THEN pct_of_postings END) AS pct_2023,
    MAX(CASE WHEN year = 2024 THEN pct_of_postings END) AS pct_2024,
    ROUND(
        MAX(CASE WHEN year = 2024 THEN pct_of_postings END) -
        MAX(CASE WHEN year = 2021 THEN pct_of_postings END), 2
    ) AS pct_point_growth_3yr
FROM skills_demand
GROUP BY 1, 2
ORDER BY pct_point_growth_3yr DESC;


-- 5b. Google skills gap vs. market — where is Google under-indexing?
CREATE OR REPLACE VIEW vw_google_skills_gap AS
WITH google_skills AS (
    SELECT skill, year, pct_of_postings AS google_pct
    FROM skills_demand WHERE company = 'Google'
),
market_avg AS (
    SELECT skill, year, ROUND(AVG(pct_of_postings), 2) AS market_avg_pct
    FROM skills_demand WHERE company != 'Google'
    GROUP BY 1, 2
)
SELECT
    g.skill,
    g.year,
    g.google_pct,
    m.market_avg_pct,
    ROUND(g.google_pct - m.market_avg_pct, 2) AS google_vs_market_gap,
    CASE
        WHEN g.google_pct < m.market_avg_pct * 0.8 THEN 'Significant Gap 🔴'
        WHEN g.google_pct < m.market_avg_pct       THEN 'Minor Gap ⚠️'
        ELSE                                             'Competitive ✅'
    END AS gap_status
FROM google_skills g
JOIN market_avg m USING (skill, year)
ORDER BY g.year, google_vs_market_gap ASC;


-- ────────────────────────────────────────────────────────────
-- SECTION 6: EXECUTIVE SUMMARY — OKR SCORECARD
-- Mimics what Google's People Analytics team presents to VPs
-- ────────────────────────────────────────────────────────────

CREATE OR REPLACE VIEW vw_executive_okr_scorecard AS
WITH base AS (
    SELECT
        j.company,
        j.year,
        COUNT(*) FILTER (WHERE j.is_filled = 1)            AS roles_filled,
        ROUND(AVG(j.days_to_fill) FILTER (WHERE j.is_filled = 1), 1) AS avg_ttf,
        (SELECT ROUND(AVG(net_flow),1) FROM vw_net_talent_flow n
         WHERE n.company = j.company AND n.year = j.year)  AS net_talent_flow,
        (SELECT ROUND(AVG(offer_acceptance_rate),1)
         FROM hiring_funnel f
         WHERE f.company = j.company AND f.year = j.year)  AS avg_offer_accept_rate
    FROM job_postings j
    GROUP BY 1, 2
)
SELECT
    company,
    year,
    roles_filled,
    avg_ttf                                             AS avg_days_to_fill,
    net_talent_flow,
    avg_offer_accept_rate,
    -- OKR traffic lights
    CASE WHEN avg_ttf <= 45 THEN '✅' WHEN avg_ttf <= 60 THEN '⚠️' ELSE '🔴' END AS ttf_okr,
    CASE WHEN net_talent_flow >= 0 THEN '✅' WHEN net_talent_flow >= -20 THEN '⚠️' ELSE '🔴' END AS flow_okr,
    CASE WHEN avg_offer_accept_rate >= 80 THEN '✅' WHEN avg_offer_accept_rate >= 65 THEN '⚠️' ELSE '🔴' END AS acceptance_okr
FROM base
ORDER BY company, year;


-- ────────────────────────────────────────────────────────────
-- SECTION 7: EXPORT VIEWS FOR POWER BI
-- ────────────────────────────────────────────────────────────

-- Run these COPY commands to produce CSVs for Power BI import:
/*
COPY (SELECT * FROM vw_net_talent_flow)           TO '../data/export_net_talent_flow.csv' (HEADER, DELIMITER ',');
COPY (SELECT * FROM vw_comp_competitiveness)      TO '../data/export_comp_benchmarks.csv' (HEADER, DELIMITER ',');
COPY (SELECT * FROM vw_time_to_fill_trends)       TO '../data/export_ttf_trends.csv'      (HEADER, DELIMITER ',');
COPY (SELECT * FROM vw_source_channel_roi)        TO '../data/export_source_roi.csv'      (HEADER, DELIMITER ',');
COPY (SELECT * FROM vw_funnel_dropoff)            TO '../data/export_funnel.csv'           (HEADER, DELIMITER ',');
COPY (SELECT * FROM vw_skills_growth_trend)       TO '../data/export_skills.csv'           (HEADER, DELIMITER ',');
COPY (SELECT * FROM vw_google_skills_gap)         TO '../data/export_skills_gap.csv'       (HEADER, DELIMITER ',');
COPY (SELECT * FROM vw_executive_okr_scorecard)   TO '../data/export_okr_scorecard.csv'    (HEADER, DELIMITER ',');
COPY (SELECT * FROM vw_google_attrition_destinations) TO '../data/export_attrition.csv'   (HEADER, DELIMITER ',');
*/
