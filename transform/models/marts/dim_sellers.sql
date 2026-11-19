{{ config(materialized='table') }}

SELECT
    seller_id,
    zip_code_prefix,
    city,
    state_code,
    state_name,
    state_region,
    is_major_seller_state
FROM {{ ref('int_sellers') }}