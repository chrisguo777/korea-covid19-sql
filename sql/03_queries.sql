-- Five analysis views.
USE covid19_korea;

-- Q1 total confirmed cases by province
-- timeprovince.confirmed is cumulative, so take the latest day instead of SUM over days.
-- Aggregate region first: it has many cities per province and would multiply the rows.
CREATE OR REPLACE VIEW province_confirmed_total AS
SELECT
    tp.province,
    tp.confirmed AS total_confirmed,
    r.lat,
    r.lon
FROM timeprovince tp
JOIN (
    SELECT province,
           ROUND(AVG(latitude), 2)  AS lat,
           ROUND(AVG(longitude), 2) AS lon
    FROM region
    GROUP BY province
) r
  ON tp.province = r.province
WHERE tp.`date` = (SELECT MAX(`date`) FROM timeprovince)
ORDER BY total_confirmed DESC;

-- Q2 top 20 patients by number of people they infected
CREATE OR REPLACE VIEW top20_super_spreaders AS
SELECT
    p1.patient_id              AS infector_id,
    p1.sex,
    p1.age,
    p1.province,
    p1.city,
    p1.contact_number,
    p1.infection_case,
    COUNT(p2.patient_id)       AS num_infected
FROM patientinfo AS p1              -- possible infector
JOIN patientinfo AS p2              -- infected patient
    ON p1.patient_id = p2.infected_by
GROUP BY
    p1.patient_id,
    p1.sex,
    p1.age,
    p1.province,
    p1.city,
    p1.contact_number,
    p1.infection_case
ORDER BY
    num_infected DESC,
    infector_id            -- fixed order for ties
LIMIT 20;

-- Q3 share of cumulative cases by age group at the end of each month
CREATE OR REPLACE VIEW age_group_monthly_p AS
WITH age_monthly AS (
    SELECT
        age,
        DATE_FORMAT(date, '%Y-%m') AS month,
        LAST_VALUE(confirmed) OVER (
            PARTITION BY age, DATE_FORMAT(date, '%Y-%m')
            ORDER BY date
            RANGE BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS age_month_end_confirmed
    FROM timeage
),

total_monthly AS (
    SELECT
        DATE_FORMAT(date, '%Y-%m') AS month,
        LAST_VALUE(confirmed) OVER (
            PARTITION BY DATE_FORMAT(date, '%Y-%m')
            ORDER BY date
            RANGE BETWEEN UNBOUNDED PRECEDING AND UNBOUNDED FOLLOWING
        ) AS month_end_total_confirmed
    FROM time
)

SELECT DISTINCT
    a.age,
    a.month,
    a.age_month_end_confirmed,
    ROUND(
        a.age_month_end_confirmed / NULLIF(t.month_end_total_confirmed, 0),
        4
    ) AS proportion
FROM age_monthly a
JOIN total_monthly t
    ON a.month = t.month
ORDER BY a.month, a.age;

-- Q4 date when each age group reached 50%, 75% and 90% of its final case count
CREATE OR REPLACE VIEW age_threshold_date AS
WITH final_totals AS (
    SELECT
        age,
        MAX(confirmed) AS total_final
    FROM timeage
    GROUP BY age
),

-- 3 thresholds for each age group: 50%, 75%, 90%
thresholds AS (
    SELECT
        age,
        '50%' AS threshold,
        total_final * 0.50 AS cutoff
    FROM final_totals
    UNION ALL
    SELECT
        age,
        '75%' AS threshold,
        total_final * 0.75 AS cutoff
    FROM final_totals
    UNION ALL
    SELECT
        age,
        '90%' AS threshold,
        total_final * 0.90 AS cutoff
    FROM final_totals
),

-- for each threshold, find the first date achieved
reached AS (
    SELECT
        th.age,
        th.threshold,
        MIN(ta.date) AS reached_date
    FROM timeage ta
    JOIN thresholds th
        ON ta.age = th.age
    WHERE ta.confirmed >= th.cutoff
    GROUP BY th.age, th.threshold
)

SELECT
    age,
    threshold,
    reached_date
FROM reached
ORDER BY
    age,
    CASE threshold
        WHEN '50%' THEN 1
        WHEN '75%' THEN 2
        WHEN '90%' THEN 3
    END;

-- Q5 confirmed cases by type of place
CREATE OR REPLACE VIEW high_risk_public_place AS
SELECT 
    CASE
        WHEN LOWER(infection_case) LIKE '%church%'          THEN 'Church'
        WHEN LOWER(infection_case) LIKE '%hospital%'
		  OR LOWER(infection_case) LIKE 'medical%'			THEN 'Hospital/Medical'
        WHEN LOWER(infection_case) LIKE '%home%' 
          OR LOWER(infection_case) LIKE '%nursing%'         THEN 'Nursing Home'
        WHEN LOWER(infection_case) LIKE '%work%' 
          OR LOWER(infection_case) LIKE '%company%'         THEN 'Workplace'
        WHEN LOWER(infection_case) LIKE '%school%' 
          OR LOWER(infection_case) LIKE '%academy%'
          OR LOWER(infection_case) LIKE '%university%'
          OR LOWER(infection_case) LIKE '%college%'			THEN 'School'
        WHEN LOWER(infection_case) LIKE '%market%' 
          OR LOWER(infection_case) LIKE '%store%'           THEN 'Market'
        WHEN LOWER(infection_case) LIKE '%gym%' 
          OR LOWER(infection_case) LIKE '%fitness%'         THEN 'Gym'
        WHEN LOWER(infection_case) LIKE '%restaurant%' 
          OR LOWER(infection_case) LIKE '%cafe%'            THEN 'Restaurant/Cafe'
        WHEN LOWER(infection_case) LIKE '%club%'     		THEN 'Club'
        WHEN LOWER(infection_case) LIKE '%community%'       THEN 'Community Cluster'
        ELSE 'Other / Unspecified'
    END AS infection_category,
    SUM(confirmed) AS total_confirmed_cases
FROM `case`
GROUP BY infection_category
order by total_confirmed_cases DESC;
