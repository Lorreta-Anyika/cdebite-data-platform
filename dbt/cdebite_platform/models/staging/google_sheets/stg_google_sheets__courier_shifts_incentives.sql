
WITH source AS (
    SELECT *
    FROM {{ source('google_sheets', 'courier_shifts_incentives') }}
),

formatted AS (
    SELECT
        -- Identifiers
        TRIM(CAST(shift_id AS VARCHAR(100))) AS shift_id,
        LOWER(TRIM(CAST(courier_id AS VARCHAR(150)))) AS courier_id,

        -- Descriptive attributes
        LOWER(TRIM(CAST(city AS VARCHAR(50)))) AS city,
        LOWER(TRIM(CAST(vehicle_type AS VARCHAR(100)))) AS vehicle_type,

        -- Financial attributes
        CAST(
            NULLIF(TRIM(CAST(base_hourly_rate AS VARCHAR(50))), '')
            AS DECIMAL(12,2)
        ) AS base_hourly_rate,

        CAST(
            NULLIF(TRIM(CAST(peak_bonus_per_order AS VARCHAR(50))), '')
            AS DECIMAL(12,2)
        ) AS peak_bonus_per_order,

        -- Shift timestamps
        CAST(
            NULLIF(TRIM(CAST(shift_start_ts AS VARCHAR(50))), '')
            AS TIMESTAMP
        ) AS shift_start_ts,

        CAST(
            NULLIF(TRIM(CAST(shift_end_ts AS VARCHAR(50))), '')
            AS TIMESTAMP
        ) AS shift_end_ts,

        -- Ingestion metadata
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted
