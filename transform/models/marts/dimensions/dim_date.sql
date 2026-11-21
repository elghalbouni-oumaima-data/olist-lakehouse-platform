
WITH dates AS (
    SELECT
        CAST(order_purchase_timestamp AS DATE) AS order_date
    FROM {{ ref('stg_orders') }}
    WHERE order_purchase_timestamp IS NOT NULL
),

calendar AS (
    SELECT
        CAST(d AS DATE) AS date
    FROM generate_series(
        (SELECT MIN(order_date) FROM dates),
        (SELECT MAX(order_date) FROM dates),
        INTERVAL 1 DAY
    ) AS t(d)
)

SELECT
    date,
    EXTRACT(DAY FROM date) AS day,
    EXTRACT(MONTH FROM date) AS month,
    STRFTIME(date, '%B') AS month_name,
    EXTRACT(QUARTER FROM date) AS quarter,
    EXTRACT(YEAR FROM date) AS year,
    STRFTIME(date, '%A') AS day_of_week
FROM calendar
