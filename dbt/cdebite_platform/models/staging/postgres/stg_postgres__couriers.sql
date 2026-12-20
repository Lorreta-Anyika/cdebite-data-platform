WITH source AS (
    SELECT *
    FROM {{ source('postgres', 'couriers') }}
),

formatted AS (
    SELECT
        courier_id,
        TRIM(full_name) AS full_name,
        phone_number AS raw_phone_number,
        TRIM(phone_number) AS phone_number,
        LOWER(TRIM(city)) AS city,
        LOWER(TRIM(vehicle_type)) AS vehicle_type,
        created_at,
        _loaded_at,
        _batch_id
    FROM source
)

SELECT *
FROM formatted