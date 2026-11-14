WITH orders AS (
    SELECT * FROM {{ ref('stg_orders') }}
)

SELECT
    order_id,
    customer_id,
    order_status,
    order_purchase_timestamp,
    
    -- 1. Calculate Actual Delivery Time (in days)
    -- We use DATE_DIFF which works in DuckDB/Postgres. 
    -- It will return NULL if the delivery date is NULL (which is correct).
    DATE_DIFF('day', order_purchase_timestamp, order_delivered_customer_date) AS actual_delivery_days,
    
    -- 2. Calculate the Estimated Delivery Time (in days)
    DATE_DIFF('day', order_purchase_timestamp, order_estimated_delivery_date) AS estimated_delivery_days,
    
    -- 3. Calculate Delay (Positive = Late, Negative = Early)
    DATE_DIFF('day', order_estimated_delivery_date, order_delivered_customer_date) AS delivery_delay_days,

     -- 4. Create a boolean flag for Late Deliveries
    CASE 
        WHEN order_delivered_customer_date > order_estimated_delivery_date THEN TRUE 
        ELSE FALSE 
    END AS is_late_delivery,

    -- 5. Extract the Order Month/Year for partitioning/BI
    DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
    DATE_TRUNC('year', order_purchase_timestamp) AS order_year,

    -- 6. Flag for successful revenue-generating orders
    CASE WHEN order_status = 'delivered' THEN TRUE ELSE FALSE END AS is_delivered,
    
    -- 7. Flag for lost revenue/failed orders
    CASE WHEN order_status IN ('canceled', 'unavailable') THEN TRUE ELSE FALSE END AS is_failed,
    
    -- 8. Flag for in-flight orders
    CASE WHEN order_status IN ('created', 'approved', 'invoiced', 'processing', 'shipped') THEN TRUE ELSE FALSE END AS is_in_transit
   

FROM orders