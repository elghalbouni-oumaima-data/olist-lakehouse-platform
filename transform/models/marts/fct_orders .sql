{{ config(materialized='table') }}

SELECT
    -- Primary & Foreign Keys
    order_id,
    customer_id,
    
    -- Status & Dates
    order_status,
    order_purchase_timestamp,
    order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    
    -- Delivery Metrics (Already calculated in your int_orders_enriched)
    actual_delivery_days,
    estimated_delivery_days,
    delivery_delay_days,
    is_late_delivery,
    
    -- Data Quality Flags
    is_delivered,
    is_failed,
    is_in_transit,
    has_delivery_anomaly

FROM {{ ref('int_orders_enriched') }}