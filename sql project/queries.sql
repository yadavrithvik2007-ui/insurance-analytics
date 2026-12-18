-- Q1: Portfolio overview
SELECT COUNT(*) AS policies,
       ROUND(SUM(exposure_capped), 0) AS total_exposure_years,
       SUM(claims_capped) AS total_claims,
       ROUND(SUM(claims_capped) / SUM(exposure_capped), 4) AS claim_frequency
FROM policies_clean;

-- Q2: What share of policies have no claims?
SELECT ROUND(100.0 * SUM(CASE WHEN claim_count = 0 THEN 1 ELSE 0 END) / COUNT(*), 2) AS pct_zero_claim
FROM policies;

-- Q3: Claim frequency by driver age band
SELECT age_band,
       ROUND(SUM(exposure_capped), 0) AS exposure,
       SUM(claims_capped) AS claims,
       ROUND(SUM(claims_capped) / SUM(exposure_capped), 4) AS frequency
FROM policies_clean
GROUP BY age_band
ORDER BY age_band;

-- Q4: Claim frequency by vehicle age band
SELECT veh_age_band,
       ROUND(SUM(exposure_capped), 0) AS exposure,
       ROUND(SUM(claims_capped) / SUM(exposure_capped), 4) AS frequency
FROM policies_clean
GROUP BY veh_age_band
ORDER BY MIN(veh_age);

-- Q5: Claim frequency by area (A = rural to F = urban)
SELECT area,
       ROUND(SUM(exposure_capped), 0) AS exposure,
       ROUND(SUM(claims_capped) / SUM(exposure_capped), 4) AS frequency
FROM policies_clean
GROUP BY area
ORDER BY area;

-- Q6: Claim frequency by fuel type
SELECT veh_gas,
       ROUND(SUM(exposure_capped), 0) AS exposure,
       ROUND(SUM(claims_capped) / SUM(exposure_capped), 4) AS frequency
FROM policies_clean
GROUP BY veh_gas;

-- Q7: Average claim severity by vehicle brand (join to claims)
SELECT p.veh_brand,
       COUNT(*) AS num_claims,
       ROUND(AVG(c.claim_amount), 0) AS avg_severity
FROM claims c
JOIN policies p ON c.policy_id = p.policy_id
GROUP BY p.veh_brand
ORDER BY avg_severity DESC;

-- Q8: Pure premium by brand (total claim cost per exposure year)
-- CTE totals claims per policy first so the join does not duplicate exposure
WITH claim_totals AS (
    SELECT policy_id, SUM(claim_amount) AS total_claims
    FROM claims
    GROUP BY policy_id
)
SELECT p.veh_brand,
       ROUND(SUM(p.exposure_capped), 0) AS exposure,
       ROUND(SUM(COALESCE(ct.total_claims, 0)) / SUM(p.exposure_capped), 2) AS pure_premium
FROM policies_clean p
LEFT JOIN claim_totals ct ON p.policy_id = ct.policy_id
GROUP BY p.veh_brand
ORDER BY pure_premium DESC;

-- Q9: Rank regions by claim frequency (window function: RANK)
WITH region_freq AS (
    SELECT region,
           SUM(claims_capped) / SUM(exposure_capped) AS frequency
    FROM policies_clean
    GROUP BY region
)
SELECT region,
       ROUND(frequency, 4) AS frequency,
       RANK() OVER (ORDER BY frequency DESC) AS freq_rank
FROM region_freq;

-- Q10: Each region's frequency relative to the portfolio average (window: SUM OVER)
WITH region_freq AS (
    SELECT region,
           SUM(claims_capped) AS claims,
           SUM(exposure_capped) AS exposure
    FROM policies_clean
    GROUP BY region
)
SELECT region,
       ROUND(claims / exposure, 4) AS frequency,
       ROUND((claims / exposure) / (SUM(claims) OVER () / SUM(exposure) OVER ()), 2) AS relativity
FROM region_freq
ORDER BY relativity DESC;

-- Q11: Cumulative share of claims by driver age (running total)
WITH by_age AS (
    SELECT driver_age, SUM(claims_capped) AS claims
    FROM policies_clean
    GROUP BY driver_age
)
SELECT driver_age,
       claims,
       ROUND(100.0 * SUM(claims) OVER (ORDER BY driver_age) / SUM(claims) OVER (), 1) AS cumulative_pct
FROM by_age
ORDER BY driver_age;

-- Q12: Top 10 riskiest segments (age band x fuel type), minimum 1,000 exposure years
WITH claim_totals AS (
    SELECT policy_id, SUM(claim_amount) AS total_claims
    FROM claims
    GROUP BY policy_id
),
segments AS (
    SELECT p.age_band, p.veh_gas,
           SUM(p.exposure_capped) AS exposure,
           SUM(COALESCE(ct.total_claims, 0)) AS cost
    FROM policies_clean p
    LEFT JOIN claim_totals ct ON p.policy_id = ct.policy_id
    GROUP BY p.age_band, p.veh_gas
    HAVING SUM(p.exposure_capped) >= 1000
)
SELECT age_band, veh_gas,
       ROUND(exposure, 0) AS exposure,
       ROUND(cost / exposure, 2) AS pure_premium
FROM segments
ORDER BY pure_premium DESC
LIMIT 10;

-- Q13: Claims history score bands vs frequency
SELECT CASE WHEN bonus_malus < 60  THEN '<60'
            WHEN bonus_malus < 80  THEN '60-79'
            WHEN bonus_malus < 100 THEN '80-99'
            WHEN bonus_malus = 100 THEN '100'
            ELSE '>100' END AS bm_band,
       ROUND(SUM(exposure_capped), 0) AS exposure,
       ROUND(SUM(claims_capped) / SUM(exposure_capped), 4) AS frequency
FROM policies_clean
GROUP BY bm_band
ORDER BY MIN(bonus_malus);

-- Q14: Consistency check - policies where ClaimNb differs from the number of rows in claims
WITH claim_rows AS (
    SELECT policy_id, COUNT(*) AS n_rows
    FROM claims
    GROUP BY policy_id
)
SELECT COUNT(*) AS policies_with_mismatch
FROM policies p
LEFT JOIN claim_rows c ON p.policy_id = c.policy_id
WHERE p.claim_count <> COALESCE(c.n_rows, 0);

-- Q15: Compare two groups - rural/mixed/urban areas
SELECT CASE WHEN area IN ('A', 'B') THEN '1 Rural (A-B)'
            WHEN area IN ('C', 'D') THEN '2 Mixed (C-D)'
            ELSE '3 Urban (E-F)' END AS area_group,
       ROUND(SUM(exposure_capped), 0) AS exposure,
       ROUND(SUM(claims_capped) / SUM(exposure_capped), 4) AS frequency
FROM policies_clean
GROUP BY area_group
ORDER BY area_group;