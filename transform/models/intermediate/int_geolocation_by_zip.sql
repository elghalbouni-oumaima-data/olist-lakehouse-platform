
-- Intermediate : géolocalisation par préfixe postal
-- Source : stg_geolocation
-- Grain : une ligne par préfixe postal

WITH geolocation AS (

    SELECT *
    FROM {{ ref('stg_geolocation') }}

),

aggregated AS (

    SELECT
        geolocation_zip_code_prefix,

        -- Coordonnées représentatives
        AVG(geolocation_lat) AS latitude,
        AVG(geolocation_lng) AS longitude,

        -- Nombre de points géographiques
        COUNT(*) AS total_geo_points

    FROM geolocation

    GROUP BY geolocation_zip_code_prefix

)

SELECT *
FROM aggregated
