WITH source AS (
    SELECT *
    FROM {{ source('s3', 'app_events') }}
),

formatted AS (
    SELECT
        event_id,
        session_id,
        user_id,
        order_id,
        restaurant_id,
        LOWER(TRIM(event_name))      AS event_name,
        event_timestamp,
        ingested_at,
        UPPER(trim(promo_code))      AS promo_code,
        LOWER(TRIM(device_platform)) AS device_platform,
        TRIM(app_version)            AS app_version,
        LOWER(TRIM(city))            AS city,
        event_properties,
        year,
        month,
        day,
        _loaded_at,
        _batch_id
    FROM source
)

SELECT * 
FROM formatted