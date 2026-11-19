WITH sellers AS (
    SELECT * FROM {{ ref('stg_sellers') }}
),

categorized_sellers AS (
    SELECT
        seller_id,
        zip_code_prefix,
        city,
        state_code,
        state_name,
        
        -- 1. Group states into their official Brazilian Regions
        CASE 
            WHEN state_code IN ('SP', 'RJ', 'MG', 'ES') THEN 'Southeast'
            WHEN state_code IN ('PR', 'RS', 'SC') THEN 'South'
            WHEN state_code IN ('BA', 'CE', 'PE', 'MA', 'PB', 'RN', 'PI', 'AL', 'SE') THEN 'Northeast'
            WHEN state_code IN ('GO', 'MT', 'MS', 'DF') THEN 'Central-West'
            WHEN state_code IN ('AM', 'PA', 'RO', 'AC', 'AP', 'RR', 'TO') THEN 'North'
            ELSE 'unknown'
        END AS state_region,
        
        -- 2. (Optional) Create a boolean flag for the major seller states
        -- This helps Power BI calculate stats on the "Top 6" vs the rest
        CASE 
            WHEN state_code IN ('SP', 'RJ', 'MG', 'PR', 'SC', 'RS') THEN TRUE 
            ELSE FALSE 
        END AS is_major_seller_state

    FROM sellers
)

SELECT * FROM categorized_sellers