
-- Modèle Staging : Customers
-- Source : MinIO Bronze (Delta Lake)
-- Objectif : standardisation des données clients

WITH source AS (

    SELECT *
    FROM delta_scan('s3://lakehouse/bronze/customers')

),

renamed AS (

    SELECT
        -- Identifiants
        TRIM(customer_id) AS customer_id,
        TRIM(customer_unique_id) AS customer_unique_id,

        -- Code postal : conserver les zéros initiaux
        LPAD(TRIM(customer_zip_code_prefix), 5, '0')
            AS customer_zip_code_prefix,

        -- Localisation
        TRIM(customer_city) AS customer_city,
        UPPER(TRIM(customer_state)) AS customer_state,

        -- Métadonnées de traçabilité
        _ingested_at,
        _source_file

    FROM source

)

SELECT *
FROM renamed
