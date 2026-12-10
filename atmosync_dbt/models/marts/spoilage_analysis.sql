WITH sensor_data AS (
    SELECT
        CONTAINER_ID,
        COMMODITY,
        TIMESTAMP,
        TEMPERATURE,
        HUMIDITY,
        TEMPERATURE_STATUS,
        HUMIDITY_STATUS,
        TOTAL_RISK_SCORE
    FROM {{ ref('container_risk_analysis') }}
),

spoilage_estimates AS (
    SELECT
        *,
        CASE
            WHEN TOTAL_RISK_SCORE >= 4 THEN 6
            WHEN TOTAL_RISK_SCORE >= 2 THEN 12
            ELSE 24
        END AS ESTIMATED_HOURS_REMAINING
    FROM sensor_data
)

SELECT
    CONTAINER_ID,
    COMMODITY,
    TIMESTAMP,
    TEMPERATURE,
    HUMIDITY,
    TOTAL_RISK_SCORE,
    ESTIMATED_HOURS_REMAINING,
    CASE
        WHEN ESTIMATED_HOURS_REMAINING <= 6 THEN 'Urgent'
        WHEN ESTIMATED_HOURS_REMAINING <= 12 THEN 'High Attention'
        ELSE 'Normal'
    END AS SPOILAGE_RISK
FROM spoilage_estimates