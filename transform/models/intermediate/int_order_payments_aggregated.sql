
-- Intermediate : agrégation des paiements par commande
-- Source : stg_order_payments
-- Grain : une ligne par order_id

WITH payments AS (

    SELECT *
    FROM {{ ref('stg_order_payments') }}

),

aggregated AS (

    SELECT
        order_id,

        -- Nombre d'enregistrements de paiement
        COUNT(*) AS total_payments,

        -- Montant total payé
        SUM(payment_value) AS total_payment_amount,

        -- Nombre de types de paiement différents
        COUNT(DISTINCT payment_type) AS payment_types_count,

        -- Nombre maximal de versements déclarés
        MAX(payment_installments) AS max_installments,

        -- Nombre de paiements avec anomalie potentielle
        COUNT(*) FILTER (
            WHERE has_quality_issue = TRUE
        ) AS payments_with_quality_issue

    FROM payments

    GROUP BY order_id

)

SELECT *
FROM aggregated
