
WITH raw_products AS (
    SELECT *
    FROM delta_scan('s3://lakehouse/bronze/products')
),

renamed_and_casted AS (
    SELECT
        product_id,

        COALESCE(
            NULLIF(TRIM(product_category_name), ''),
            'unknown'
        ) AS category_name,

        TRY_CAST(NULLIF(TRIM(product_name_lenght::VARCHAR), '') AS INTEGER)
            AS name_length,

        TRY_CAST(NULLIF(TRIM(product_description_lenght::VARCHAR), '') AS INTEGER)
            AS description_length,

        TRY_CAST(NULLIF(TRIM(product_photos_qty::VARCHAR), '') AS INTEGER)
            AS photo_count,

        TRY_CAST(NULLIF(TRIM(product_weight_g::VARCHAR), '') AS INTEGER)
            AS weight_g,

        TRY_CAST(NULLIF(TRIM(product_length_cm::VARCHAR), '') AS INTEGER)
            AS length_cm,

        TRY_CAST(NULLIF(TRIM(product_height_cm::VARCHAR), '') AS INTEGER)
            AS height_cm,

        TRY_CAST(NULLIF(TRIM(product_width_cm::VARCHAR), '') AS INTEGER)
            AS width_cm

    FROM raw_products
)

SELECT * FROM renamed_and_casted
