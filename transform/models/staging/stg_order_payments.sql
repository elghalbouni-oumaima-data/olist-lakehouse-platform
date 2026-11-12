
-- Modèle Staging : Order Payments
-- Source : MinIO Bronze Delta Lake
-- Objectif : typage et contrôles de qualité

WITH source AS (

    SELECT *
    FROM delta_scan('s3://lakehouse/bronze/order_payments')

),

cleaned AS (

    SELECT

        -- Identifiant de commande
        TRIM(order_id) AS order_id,

        -- Séquence du paiement
        TRY_CAST(
            payment_sequential AS INTEGER
        ) AS payment_sequential,

        -- Type de paiement
        LOWER(TRIM(payment_type))
            AS payment_type,

        -- Nombre de versements
        TRY_CAST(
            payment_installments AS INTEGER
        ) AS payment_installments,

        -- Montant en BRL
        TRY_CAST(
            payment_value AS DECIMAL(18, 2)
        ) AS payment_value,

        -- Métadonnées
        _ingested_at,
        _source_file

    FROM source

),

validated AS (

    SELECT
        *,

        CASE
            WHEN payment_value IS NULL
              OR payment_value <= 0
              OR payment_type IS NULL
              OR payment_type = ''
              OR payment_type = 'not_defined'
              OR payment_installments IS NULL
              OR payment_installments <= 0
              OR payment_sequential IS NULL
              OR payment_sequential <= 0
            THEN TRUE
            ELSE FALSE
        END AS has_quality_issue

    FROM cleaned

)

SELECT *
FROM validated
