
-- Vérifier les bornes géographiques mondiales.

SELECT *
FROM {{ ref('stg_geolocation') }}

WHERE geolocation_lat NOT BETWEEN -90 AND 90
   OR geolocation_lng NOT BETWEEN -180 AND 180
   OR geolocation_lat IS NULL
   OR geolocation_lng IS NULL
