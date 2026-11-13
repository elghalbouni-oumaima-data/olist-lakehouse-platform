
-- Modèle Staging : Order Items
-- Source : MinIO Bronze Delta Lake
-- Objectif : standardiser les lignes de commande

WITH source AS (

    SELECT *
    FROM delta_scan('s3://lakehouse/bronze/order_items')

),

cleaned AS (

    SELECT

        -- Identifiants
        TRIM(order_id) AS order_id,

        TRY_CAST(order_item_id AS INTEGER)
            AS order_item_id,

        TRIM(product_id) AS product_id,

        TRIM(seller_id) AS seller_id,

        -- Date limite d'expédition
        TRY_CAST(
            shipping_limit_date AS TIMESTAMP
        ) AS shipping_limit_date,

        -- Montants en BRL
        TRY_CAST(price AS DECIMAL(18, 2))
            AS price,

        TRY_CAST(freight_value AS DECIMAL(18, 2))
            AS freight_value,

        -- Traçabilité
        _ingested_at,
        _source_file

    FROM source

)

SELECT *
FROM cleaned
