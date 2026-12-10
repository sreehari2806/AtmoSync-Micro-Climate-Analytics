
WITH risk_data AS (

    SELECT *
    FROM {{ ref('container_risk_analysis') }}

),

container_summary AS (

    SELECT
        CONTAINER_ID,
        COMMODITY,

        COUNT(*) AS TOTAL_READINGS,

        SUM(
            CASE WHEN RISK_LEVEL = 'High Risk'
            THEN 1 ELSE 0 END
        ) AS HIGH_RISK_READINGS,

        SUM(
            CASE WHEN RISK_LEVEL = 'Medium Risk'
            THEN 1 ELSE 0 END
        ) AS MEDIUM_RISK_READINGS,

        SUM(
            CASE WHEN RISK_LEVEL = 'Low Risk'
            THEN 1 ELSE 0 END
        ) AS LOW_RISK_READINGS,

        MAX(TOTAL_RISK_SCORE) AS MAX_RISK_SCORE

    FROM risk_data

    WHERE CONTAINER_ID NOT LIKE 'TEST%'

    GROUP BY CONTAINER_ID, COMMODITY

)

SELECT
    *,

    CASE
        WHEN HIGH_RISK_READINGS >= 10 THEN 'Critical'
        WHEN HIGH_RISK_READINGS >= 3 THEN 'High'
        WHEN MEDIUM_RISK_READINGS >= 10 THEN 'Moderate'
        ELSE 'Low'
    END AS CONTAINER_RISK_LEVEL

FROM container_summary
