WITH raw_order_reviews AS (
    -- Read directly from the Delta table in MinIO
    SELECT * FROM delta_scan('s3://lakehouse/bronze/order_reviews')
),

cleaned_and_casted AS (
    SELECT
        review_id,
        order_id,
        
        -- Keep the text columns for sentiment analysis/NLP later
        review_comment_title AS comment_title,
        review_comment_message AS comment_message,
        
        -- Cast to INTEGER for calculations (e.g., average score)
        CAST(review_score AS INTEGER) AS score,
        
        -- Cast to TIMESTAMP to calculate response times later
        CAST(review_creation_date AS TIMESTAMP) AS creation_date,
        CAST(review_answer_timestamp AS TIMESTAMP) AS answer_timestamp,
        _ingested_at,
        _source_file
        
    FROM raw_order_reviews
)

SELECT * FROM cleaned_and_casted