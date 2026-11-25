WITH raw_orders AS (
    -- Read directly from the Delta table in MinIO
    SELECT * FROM delta_scan('s3://lakehouse/bronze/orders')
),

cleaned_and_casted AS (
    SELECT
        order_id,
        customer_id,
        
        -- Standardize status text
        COALESCE(TRIM(order_status), 'unknown') AS order_status,
        
        -- Cast to TIMESTAMP (not DATE) to preserve time-of-day granularity
        CAST(order_purchase_timestamp AS TIMESTAMP) AS order_purchase_timestamp,
        CAST(order_approved_at AS TIMESTAMP) AS order_approved_at,
        CAST(order_delivered_carrier_date AS TIMESTAMP) AS order_delivered_carrier_date,
        CAST(order_delivered_customer_date AS TIMESTAMP) AS order_delivered_customer_date,
        CAST(order_estimated_delivery_date AS TIMESTAMP) AS order_estimated_delivery_date,
        _ingested_at,
        _source_file
        
    FROM raw_orders
)

SELECT * FROM cleaned_and_casted
