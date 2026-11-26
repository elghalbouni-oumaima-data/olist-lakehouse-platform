
WITH orders AS (

    SELECT *
    FROM {{ ref('stg_orders') }}

),

orders_enriched AS (

    SELECT *
    FROM {{ ref('int_orders') }}

)

SELECT
    -- Identifiants
    o.order_id,
    o.customer_id,

    -- Statut et dates
    o.order_status,
    CAST(o.order_purchase_timestamp AS DATE) AS order_date,
    o.order_purchase_timestamp,
    o.order_approved_at,
    o.order_delivered_carrier_date,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,

    -- Indicateurs de livraison
    TRY_CAST(NULLIF(TRIM(o.order_approved_at::VARCHAR), '') AS TIMESTAMP)
    AS order_approved_at,

    TRY_CAST(NULLIF(TRIM(o.order_delivered_carrier_date::VARCHAR), '') AS TIMESTAMP)
    AS order_delivered_carrier_date,

    TRY_CAST(NULLIF(TRIM(o.order_delivered_customer_date::VARCHAR), '') AS TIMESTAMP)
    AS order_delivered_customer_date,

    TRY_CAST(NULLIF(TRIM(o.order_estimated_delivery_date::VARCHAR), '') AS TIMESTAMP)
    AS order_estimated_delivery_date,

    -- Indicateurs de qualité
    e.is_delivered,
    e.is_failed,
    e.is_in_transit,
    e.has_delivery_anomaly

FROM orders AS o

LEFT JOIN orders_enriched AS e
    ON o.order_id = e.order_id
