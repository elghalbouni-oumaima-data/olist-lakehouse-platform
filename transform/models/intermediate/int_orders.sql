WITH orders AS (
    SELECT * FROM {{ ref('stg_orders') }}
)

SELECT
    order_id,
    customer_id,
    order_status,
     order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    
    -- ==========================================
    -- 1. DATE CALCULATIONS (Safeguarded against NULLs)
    -- ==========================================
    -- DATE_DIFF automatically returns NULL if one of the dates is NULL.
    DATE_DIFF('day', order_purchase_timestamp, order_delivered_customer_date) AS actual_delivery_days,
    DATE_DIFF('day', order_purchase_timestamp, order_estimated_delivery_date) AS estimated_delivery_days,
    
    -- Delay calculation (Positive = Late, Negative = Early)
    DATE_DIFF('day', order_estimated_delivery_date, order_delivered_customer_date) AS delivery_delay_days,

    -- Late delivery flag (Explicitly handle NULLs so it doesn't break BI tools)
    CASE 
        WHEN order_delivered_customer_date IS NOT NULL 
         AND order_estimated_delivery_date IS NOT NULL 
         AND order_delivered_customer_date > order_estimated_delivery_date THEN TRUE 
        ELSE FALSE 
    END AS is_late_delivery,

    -- ==========================================
    -- 2. DATE PART EXTRACTIONS
    -- ==========================================
    DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
    DATE_TRUNC('year', order_purchase_timestamp) AS order_year,

    -- ==========================================
    -- 3. STATUS FLAGS (For easy filtering in BI)
    -- ==========================================
    CASE WHEN order_status = 'delivered' THEN TRUE ELSE FALSE END AS is_delivered,
    CASE WHEN order_status IN ('canceled', 'unavailable') THEN TRUE ELSE FALSE END AS is_failed,
    CASE WHEN order_status IN ('created', 'approved', 'invoiced', 'processing', 'shipped') THEN TRUE ELSE FALSE END AS is_in_transit,

    -- ==========================================
    -- 4. 🚨 DATA QUALITY / ANOMALY FLAGS (Based on EDA)
    -- ==========================================
    -- Flag 1: Delivered but missing delivery date (The logical contradiction)
    CASE 
        WHEN order_status = 'delivered' AND order_delivered_customer_date IS NULL THEN TRUE 
        ELSE FALSE 
    END AS is_delivered_without_date,

    -- Flag 2: Delivered but missing carrier handover date
    CASE 
        WHEN order_status = 'delivered' AND order_delivered_carrier_date IS NULL THEN TRUE 
        ELSE FALSE 
    END AS is_delivered_without_carrier,

    -- Flag 3: Delivered but payment was never approved
    CASE 
        WHEN order_status = 'delivered' AND order_approved_at IS NULL THEN TRUE 
        ELSE FALSE 
    END AS is_delivered_without_approval,

    -- Flag 4: Overall "Has Quality Issue" flag
    -- If any of the above are true, this is a dirty record.
    CASE 
        WHEN (order_status = 'delivered' AND order_delivered_customer_date IS NULL) OR
             (order_status = 'delivered' AND order_delivered_carrier_date IS NULL) OR
             (order_status = 'delivered' AND order_approved_at IS NULL) 
        THEN TRUE 
        ELSE FALSE 
    END AS has_delivery_anomaly

FROM orders