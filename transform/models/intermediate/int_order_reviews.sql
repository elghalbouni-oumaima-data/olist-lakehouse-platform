WITH reviews AS (
    SELECT * FROM {{ ref('stg_order_reviews') }}
)

SELECT
    order_id,    
    -- How many reviews did this order receive?
    COUNT(review_id) AS total_reviews,
    
    -- What was the latest score they gave? (We use QUALIFY or MAX for this)
    -- For simplicity, we take the average and the latest score.
    ROUND(AVG(score), 2) AS average_review_score,
    
    -- Get the score of the most recent review (using the answer_timestamp)
    ARG_MAX(score, answer_timestamp) AS latest_review_score,
    
    MIN(score) AS lowest_score,
    MAX(score) AS highest_score,
    ARG_MAX(review_id, answer_timestamp) AS latest_review_id,
    MAX(creation_date) AS last_review_date,
    -- Create a sentiment category for Power BI
    -- CASE 
    --     WHEN score >= 4 THEN 'Positive'
    --     WHEN score = 3 THEN 'Neutral'
    --     WHEN score <= 2 THEN 'Negative'
    --     ELSE 'Unknown'
    -- END AS sentiment

FROM reviews
GROUP BY order_id