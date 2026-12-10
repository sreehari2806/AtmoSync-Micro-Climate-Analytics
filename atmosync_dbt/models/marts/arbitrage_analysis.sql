
WITH route_data AS (

    SELECT *
    FROM {{ ref('route_analytics') }}

),

price_data AS (

    SELECT
        COMMODITY,
        MARKET,
        UNIT,
        CURRENCY,
        PRICE_DATE,
        AVERAGE_PRICE

    FROM {{ ref('market_price_comparison') }}

    QUALIFY ROW_NUMBER() OVER (
        PARTITION BY COMMODITY, MARKET
        ORDER BY PRICE_DATE DESC
    ) = 1

),

risk_data AS (

    SELECT
        COMMODITY,

        CASE MAX(
            CASE
                WHEN CONTAINER_RISK_LEVEL = 'Critical' THEN 4
                WHEN CONTAINER_RISK_LEVEL = 'High' THEN 3
                WHEN CONTAINER_RISK_LEVEL = 'Moderate' THEN 2
                WHEN CONTAINER_RISK_LEVEL = 'Low' THEN 1
                ELSE 0
            END
        )
            WHEN 4 THEN 'Critical'
            WHEN 3 THEN 'High'
            WHEN 2 THEN 'Moderate'
            WHEN 1 THEN 'Low'
            ELSE 'Unknown'
        END AS CONTAINER_RISK_LEVEL

    FROM {{ ref('container_risk_summary') }}

    GROUP BY COMMODITY

),

origin_prices AS (

    SELECT
        COMMODITY,
        MARKET,
        AVERAGE_PRICE AS ORIGIN_PRICE,
        UNIT,
        CURRENCY,
        PRICE_DATE

    FROM price_data

),

destination_prices AS (

    SELECT
        COMMODITY,
        MARKET,
        AVERAGE_PRICE AS DESTINATION_PRICE

    FROM price_data

)

SELECT
    r.ROUTE_DATE,
    r.ORIGIN,
    r.DESTINATION,
    r.COMMODITY,

    r.AVERAGE_DISTANCE_KM,
    r.AVERAGE_TRAVEL_HOURS,

    o.ORIGIN_PRICE,
    d.DESTINATION_PRICE,

    d.DESTINATION_PRICE - o.ORIGIN_PRICE
        AS POTENTIAL_PRICE_DIFFERENCE,

    o.UNIT,
    o.CURRENCY,
    o.PRICE_DATE AS MARKET_PRICE_DATE,

    COALESCE(risk.CONTAINER_RISK_LEVEL, 'Unknown')
        AS CONTAINER_RISK_LEVEL,

    CASE
        WHEN d.DESTINATION_PRICE > o.ORIGIN_PRICE
        THEN 'Positive Price Opportunity'
        ELSE 'No Positive Price Opportunity'
    END AS ARBITRAGE_STATUS

FROM route_data r

JOIN origin_prices o
    ON r.COMMODITY = o.COMMODITY
    AND r.ORIGIN = o.MARKET

JOIN destination_prices d
    ON r.COMMODITY = d.COMMODITY
    AND r.DESTINATION = d.MARKET

LEFT JOIN risk_data risk
    ON r.COMMODITY = risk.COMMODITY
