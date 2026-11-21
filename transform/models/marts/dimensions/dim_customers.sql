
WITH customers AS (

    SELECT *
    FROM {{ ref('stg_customers') }}

),

geolocation AS (

    SELECT *
    FROM {{ ref('int_geolocation_by_zip') }}

)

SELECT
    c.customer_id,
    c.customer_unique_id,
    c.customer_zip_code_prefix,
    c.customer_city,
    c.customer_state,

    g.latitude,
    g.longitude

FROM customers AS c

LEFT JOIN geolocation AS g
    ON c.customer_zip_code_prefix =
       g.geolocation_zip_code_prefix
