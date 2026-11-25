WITH raw_sellers AS (
    -- Read directly from the Delta table in MinIO
    SELECT * FROM delta_scan('s3://lakehouse/bronze/sellers')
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
        COALESCE((s.seller_state), 'unknown') AS state_code,
        
        -- Cast zip code to VARCHAR to preserve leading zeros (e.g., '01001')
        CAST(s.seller_zip_code_prefix AS VARCHAR) AS zip_code_prefix,
        
        -- Get the full state name from the seed. 
        -- Fallback to 'unknown' if the code is not found in the seed.
        COALESCE(TRIM(st.nome), 'unknown') AS state_name,
        s._ingested_at,
        s._source_file
        
    FROM raw_sellers s
    LEFT JOIN states st
        ON TRIM(s.seller_state) = TRIM(st.SIGLA) 
)

SELECT * FROM cleaned_and_casted