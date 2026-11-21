
{{ config(materialized='table') }}

WITH payments AS (

    SELECT *
    FROM {{ ref('stg_order_payments') }}

),

orders AS (

    SELECT *
    FROM {{ ref('stg_orders') }}

)

SELECT
    -- Identifiants du paiement
    p.order_id,
    p.payment_sequential,

    -- Clés des dimensions
    o.customer_id,
    CAST(o.order_purchase_timestamp AS DATE) AS order_date,
    p.payment_type,

    -- Informations du paiement
    p.payment_installments,

    -- Mesure financière
    p.payment_value,

    -- Contrôle qualité
    p.has_quality_issue,

    -- Statut de la commande
    o.order_status

FROM payments AS p

LEFT JOIN orders AS o
    ON p.order_id = o.order_id
