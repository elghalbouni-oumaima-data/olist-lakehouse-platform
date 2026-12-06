
-- WITH order_items AS (

--     SELECT *
--     FROM {{ ref('stg_order_items') }}

-- ),

-- orders AS (

--     SELECT *
--     FROM {{ ref('stg_orders') }}

-- )

-- SELECT
--     -- Identifiants
--     i.order_id,
--     i.order_item_id,

--     -- Clés des dimensions
--     o.customer_id,
--     i.product_id,
--     i.seller_id,

--     -- Informations de la commande
--     CAST(o.order_purchase_timestamp AS DATE) AS order_date,
--     o.order_status,

--     -- Informations de l'article
--     i.shipping_limit_date,

--     -- Mesures financières
--     i.price,
--     i.freight_value,
--     i.price + i.freight_value AS total_amount

-- FROM order_items AS i

-- LEFT JOIN orders AS o
--     ON i.order_id = o.order_id



WITH order_items AS (

    SELECT *
    FROM {{ ref('stg_order_items') }}

),


SELECT
    -- Identifiants
    i.order_id,
    i.order_item_id,

    -- Clés des dimensions
    i.product_id,
    i.seller_id,


    -- Informations de l'article
    i.shipping_limit_date,

    -- Mesures financières
    i.price,
    i.freight_value,
    i.price + i.freight_value AS total_amount

FROM order_items AS i



