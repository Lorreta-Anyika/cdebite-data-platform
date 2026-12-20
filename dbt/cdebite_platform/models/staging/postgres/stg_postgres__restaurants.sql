WITH source AS (
    SELECT *
    FROM {{ source('postgres', 'restaurants') }}
),

formatted AS (
    SELECT
        restaurant_id,

        TRIM(restaurant_name) AS restaurant_name,
        LOWER(TRIM(cuisine_type)) AS cuisine_type,

        LOWER(TRIM(city)) AS city,
        TRIM(street_address) AS street_address,

        latitude,
        longitude,
        avg_prep_time_mins,
        is_active,

        created_at,
        updated_at,
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted