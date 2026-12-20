WITH source AS (
    SELECT *
    FROM {{ source('raw_data', 'couriers') }}
),

formatted AS (
    SELECT
        courier_id,
        INITCAP(TRIM(full_name)) AS full_name,
        phone_number,
        INITCAP(TRIM(city)) AS city,
        LOWER(TRIM(vehicle_type)) AS vehicle_type,
        created_at,
        _loaded_at,
        _batch_id
    FROM source
)

SELECT *
FROM formatted