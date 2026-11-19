
-- Modèle Intermediate : agrégation des articles par commande
-- Source : stg_order_items
-- Grain : une ligne par order_id

WITH order_items AS (

    SELECT *
    FROM {{ ref('stg_order_items') }}

),

aggregated AS (

    SELECT
        order_id,

        -- Nombre d'articles
        COUNT(*) AS total_items,

        -- Nombre de produits distincts
        COUNT(DISTINCT product_id) AS total_products,

        -- Nombre de vendeurs distincts
        COUNT(DISTINCT seller_id) AS total_sellers,

        -- Montant total des produits
        SUM(price) AS total_price,

        -- Frais de livraison
        SUM(freight_value) AS total_freight,

        -- Montant total produits + livraison
        SUM(price + freight_value) AS total_order_amount

    FROM order_items

    GROUP BY order_id

)

SELECT *
FROM aggregated
