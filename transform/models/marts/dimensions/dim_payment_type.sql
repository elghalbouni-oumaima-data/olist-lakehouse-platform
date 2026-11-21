
SELECT DISTINCT
    payment_type

FROM {{ ref('stg_order_payments') }}

WHERE payment_type IS NOT NULL
  AND TRIM(payment_type) <> ''
