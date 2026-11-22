{{ config(materialized='table') }}

SELECT
    review_id,
    order_id,
    
    -- Keep the text columns for sentiment analysis/NLP later
    -- review_comment_title AS comment_title,
    -- review_comment_message AS comment_message,
    
    -- Cast to INTEGER for calculations (e.g., average score)
    score,
    
    -- Cast to TIMESTAMP to calculate response times later
    creation_date,
    answer_timestamp
        

FROM {{ ref('stg_order_reviews') }}