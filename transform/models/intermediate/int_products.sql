WITH products AS (
    SELECT * FROM {{ ref('stg_products') }}
),

translations AS (
    SELECT * FROM {{ ref('stg_category_translation') }}
),

enriched_products AS (
    SELECT
        p.product_id,
        
        -- 1. Get the English category name (fallback to Portuguese if missing)
        COALESCE(t.product_category_name_english, p.category_name) AS category_name_en,
        
        -- 2. Group the Long Tail (Top 15 categories vs Other)
        CASE 
            WHEN t.product_category_name_english IN (
                'bed_bath_table', 'sports_leisure', 'furniture_decor', 
                'health_beauty', 'housewares', 'computers_accessories', 
                'auto', 'toys', 'watches_gifts', 'telephony', 
                'baby', 'perfumery', 'stationery', 'fashion_bags_accessories', 
                'cool_stuff'
            ) THEN t.product_category_name_english
            ELSE 'Other / Niche'
        END AS category_grouped,
        
        -- 3. Product dimensions and weight
        p.weight_g,
        p.length_cm,
        p.height_cm,
        p.width_cm,
        
        -- 4. Calculate Volume (Length x Height x Width in cm3)
        (p.length_cm * p.height_cm * p.width_cm) AS volume_cm3,
        
        -- 5. Keep photo count for correlation analysis
        p.photo_count

    FROM products p
    LEFT JOIN translations t 
        ON p.category_name = t.product_category_name
)

SELECT * FROM enriched_products