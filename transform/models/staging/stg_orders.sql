
WITH raw_orders AS (
    SELECT *
    FROM delta_scan('s3://lakehouse/bronze/orders')
),

cleaned_and_casted AS (
    SELECT
        order_id,
        customer_id,

        COALESCE(NULLIF(TRIM(order_status), ''), 'unknown') AS order_status,

        TRY_CAST(NULLIF(TRIM(order_purchase_timestamp), '') AS TIMESTAMP)
            AS order_purchase_timestamp,

        TRY_CAST(NULLIF(TRIM(order_approved_at), '') AS TIMESTAMP)
            AS order_approved_at,

        TRY_CAST(NULLIF(TRIM(order_delivered_carrier_date), '') AS TIMESTAMP)
            AS order_delivered_carrier_date,

        TRY_CAST(NULLIF(TRIM(order_delivered_customer_date), '') AS TIMESTAMP)
            AS order_delivered_customer_date,

        TRY_CAST(NULLIF(TRIM(order_estimated_delivery_date), '') AS TIMESTAMP)
            AS order_estimated_delivery_date

    FROM raw_orders
)

SELECT * FROM cleaned_and_casted
