
WITH sensor_data AS (

    SELECT *
    FROM {{ ref('stg_sensor_readings') }}

),

risk_calculation AS (

    SELECT
        TIMESTAMP,
        CONTAINER_ID,
        COMMODITY,
        TEMPERATURE,
        HUMIDITY,
        VIBRATION,
        TEMPERATURE_STATUS,
        HUMIDITY_STATUS,
        CONTAINER_STATUS,

        CASE
            WHEN TEMPERATURE_STATUS = 'Normal' THEN 0
            ELSE 2
        END AS TEMPERATURE_RISK_POINTS,

        CASE
            WHEN HUMIDITY_STATUS = 'Normal' THEN 0
            ELSE 2
        END AS HUMIDITY_RISK_POINTS

    FROM sensor_data

),

final_risk AS (

    SELECT
        *,
        TEMPERATURE_RISK_POINTS
        + HUMIDITY_RISK_POINTS AS TOTAL_RISK_SCORE

    FROM risk_calculation

)

SELECT
    *,
    CASE
        WHEN TOTAL_RISK_SCORE = 0 THEN 'Low Risk'
        WHEN TOTAL_RISK_SCORE = 2 THEN 'Medium Risk'
        ELSE 'High Risk'
    END AS RISK_LEVEL

FROM final_risk
