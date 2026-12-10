
WITH market_prices AS (

    SELECT
        COMMODITY,
        MARKET,
        UNIT,
        CURRENCY,
        PRICE_DATE,
        AVG(PRICE_PER_UNIT) AS AVERAGE_PRICE

    FROM {{ ref('sensor_market_prices') }}

    GROUP BY
        COMMODITY,
        MARKET,
        UNIT,
        CURRENCY,
        PRICE_DATE

),

price_comparison AS (

    SELECT
        *,

        MAX(AVERAGE_PRICE) OVER (
            PARTITION BY COMMODITY, UNIT, CURRENCY, PRICE_DATE
        ) AS BEST_MARKET_PRICE

    FROM market_prices

)

SELECT
    *,

    CASE
        WHEN AVERAGE_PRICE = BEST_MARKET_PRICE
        THEN 'Best Price Market'
        ELSE 'Other Market'
    END AS MARKET_RANK

FROM price_comparison
