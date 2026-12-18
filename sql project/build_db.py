import duckdb

con = duckdb.connect("insurance.db")

con.execute("""
CREATE OR REPLACE TABLE policies AS
SELECT
    CAST(IDpol AS BIGINT) AS policy_id,
    ClaimNb               AS claim_count,
    Exposure              AS exposure,
    Area                  AS area,
    VehPower              AS veh_power,
    VehAge                AS veh_age,
    DrivAge               AS driver_age,
    BonusMalus            AS bonus_malus,
    VehBrand              AS veh_brand,
    VehGas                AS veh_gas,
    Density               AS density,
    Region                AS region
FROM read_csv_auto('data/freMTPL2freq.csv');
""")

con.execute("""
CREATE OR REPLACE TABLE claims AS
SELECT
    row_number() OVER ()      AS claim_id,
    CAST(IDpol AS BIGINT)     AS policy_id,
    ClaimAmount               AS claim_amount
FROM read_csv_auto('data/freMTPL2sev.csv');
""")

con.execute("""
CREATE OR REPLACE VIEW policies_clean AS
SELECT *,
    LEAST(claim_count, 4) AS claims_capped,
    LEAST(exposure, 1)    AS exposure_capped,
    CASE WHEN driver_age < 26 THEN '18-25'
         WHEN driver_age < 36 THEN '26-35'
         WHEN driver_age < 46 THEN '36-45'
         WHEN driver_age < 56 THEN '46-55'
         WHEN driver_age < 66 THEN '56-65'
         ELSE '66+' END AS age_band,
    CASE WHEN veh_age < 3  THEN '0-2'
         WHEN veh_age < 6  THEN '3-5'
         WHEN veh_age < 11 THEN '6-10'
         ELSE '11+' END AS veh_age_band
FROM policies;
""")
print("Built.")