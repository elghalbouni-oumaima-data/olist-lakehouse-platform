WITH raw_products AS (
    -- Read directly from the Delta table in MinIO!
    SELECT * FROM delta_scan('s3://lakehouse/bronze/products')
),

renamed_and_casted AS (
    SELECT
        product_id,
        
        -- Handle missing categories
        COALESCE(product_category_name, 'unknown') AS category_name,
        
        -- Fix the famous Olist typos
        CAST(product_name_lenght AS INTEGER) AS name_length,
        CAST(product_description_lenght AS INTEGER) AS description_length,
        
        -- Cast to integer (handling the float issue )
        TRY_CAST(NULLIF(product_photos_qty, '') AS INTEGER) AS photo_count,
        
        -- Cast dimensions and weight
        TRY_CAST(NULLIF(product_weight_g, '') AS INTEGER) AS weight_g,
        TRY_CAST(NULLIF(product_length_cm, '') AS INTEGER) AS length_cm,
        TRY_CAST(NULLIF(product_height_cm, '') AS INTEGER) AS height_cm,
        TRY_CAST(NULLIF(product_width_cm, '') AS INTEGER) AS width_cm,
        _ingested_at,
        _source_file

    FROM raw_products
)

SELECT * FROM renamed_and_casted
