WITH raw_sellers AS (
    -- Read directly from the Delta table in MinIO
    SELECT * FROM delta_scan('s3://lakehouse/raw/sellers')
),

states AS (
    -- Refers to the seed file containing state codes and names
    SELECT * FROM {{ ref('brazilian_states') }}
),

cleaned_and_casted AS (
    SELECT
        s.seller_id,
        
        -- Handle missing cities
        COALESCE(s.seller_city, 'unknown') AS city,
        
        -- Keep the original state code (e.g., 'SP')
        COALESCE(s.seller_state, 'unknown') AS state_code,
        
        -- Cast zip code to VARCHAR to preserve leading zeros (e.g., '01001')
        CAST(s.seller_zip_code_prefix AS VARCHAR) AS zip_code_prefix,
        
        -- Get the full state name from the seed. 
        -- Fallback to 'unknown' if the code is not found in the seed.
        COALESCE(st.state_name, 'unknown') AS state_name
        
    FROM raw_sellers s
    LEFT JOIN states st
        -- Make sure 'state_code' matches the exact column name in your CSV!
        ON s.seller_state = st.state_code 
)

SELECT * FROM cleaned_and_casted