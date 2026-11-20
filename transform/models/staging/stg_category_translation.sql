WITH raw_translation AS (
    -- Read directly from the Delta table in MinIO
    SELECT * FROM delta_scan('s3://lakehouse/bronze/category_translation')
),

cleaned_and_casted AS (
    SELECT
        -- 1. Trim whitespace to ensure our JOINs with the products table don't fail
        TRIM(product_category_name) AS product_category_name,
        
        -- 2. Trim the English translation as well
        TRIM(product_category_name_english) AS product_category_name_english

    FROM raw_translation
)

SELECT * FROM cleaned_and_casted