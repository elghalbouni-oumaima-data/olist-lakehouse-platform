
-- Modèle Staging : Geolocation
-- Source : MinIO Bronze Delta Lake
-- Objectif : typage, standardisation et déduplication

WITH source AS (

    SELECT *
    FROM delta_scan('s3://lakehouse/bronze/geolocation')

),

cleaned AS (

    SELECT
        -- Préfixe postal sur 5 caractères
        LPAD(
            TRIM(geolocation_zip_code_prefix),
            5,
            '0'
        ) AS geolocation_zip_code_prefix,

        -- Coordonnées géographiques
        TRY_CAST(
            geolocation_lat AS DOUBLE
        ) AS geolocation_lat,

        TRY_CAST(
            geolocation_lng AS DOUBLE
        ) AS geolocation_lng,

        -- Localisation
        TRIM(geolocation_city) AS geolocation_city,

        UPPER(TRIM(geolocation_state))
            AS geolocation_state,

        -- Traçabilité
        _ingested_at,
        _source_file

    FROM source

),

deduplicated AS (

    SELECT DISTINCT
        geolocation_zip_code_prefix,
        geolocation_lat,
        geolocation_lng,
        geolocation_city,
        geolocation_state,
        _ingested_at,
        _source_file
    FROM cleaned

)

SELECT *
FROM deduplicated
