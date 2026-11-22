{{ config(materialized='table') }}

SELECT
    product_id,
    category_name_en,
    category_grouped,
    weight_g,
    length_cm,
    height_cm,
    volume_cm3,
    photo_count
FROM {{ ref('int_products') }}