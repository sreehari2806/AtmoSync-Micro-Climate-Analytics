
WITH latest_spoilage AS (

    SELECT
        CONTAINER_ID,
        COMMODITY,
        TIMESTAMP,
        TOTAL_RISK_SCORE,
        ESTIMATED_HOURS_REMAINING,
        SPOILAGE_RISK

    FROM {{ ref('spoilage_analysis') }}

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY CONTAINER_ID
        ORDER BY TIMESTAMP DESC
    ) = 1

),

route_options AS (

    SELECT
        ROUTE_ID,
        CONTAINER_ID,
        COMMODITY,
        ORIGIN,
        DESTINATION,
        DISTANCE_KM,
        ESTIMATED_TRAVEL_HOURS,
        ROUTE_DATE

    FROM {{ ref('mock_route_history') }}

)

SELECT
    s.CONTAINER_ID,
    s.COMMODITY,
    s.TIMESTAMP AS LATEST_SENSOR_TIMESTAMP,
    s.TOTAL_RISK_SCORE,
    s.ESTIMATED_HOURS_REMAINING,
    s.SPOILAGE_RISK,

    r.ROUTE_ID,
    r.ORIGIN,
    r.DESTINATION,
    r.DISTANCE_KM,
    r.ESTIMATED_TRAVEL_HOURS,
    r.ROUTE_DATE,

    ROUND(
        s.ESTIMATED_HOURS_REMAINING - r.ESTIMATED_TRAVEL_HOURS,
        2
    ) AS TIME_BUFFER_HOURS,

    CASE
        WHEN r.ESTIMATED_TRAVEL_HOURS
             <= s.ESTIMATED_HOURS_REMAINING
        THEN 'Within Estimated Time Window'
        ELSE 'Exceeds Estimated Time Window'
    END AS TRAVEL_FEASIBILITY

FROM latest_spoilage s

INNER JOIN route_options r
    ON s.CONTAINER_ID = r.CONTAINER_ID
    AND s.COMMODITY = r.COMMODITY
