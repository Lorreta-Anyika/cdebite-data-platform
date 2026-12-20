
WITH source AS (
    SELECT *
    FROM {{ source('google_sheets', 'restaurant_commission_contracts') }}
),

formatted AS (
    SELECT
        -- Identifiers
        TRIM(CAST(contract_id AS VARCHAR(100))) AS contract_id,
        LOWER(TRIM(CAST(restaurant_id AS VARCHAR(150)))) AS restaurant_id,

        -- Descriptive attributes
        TRIM(CAST(restaurant_name AS VARCHAR(150))) AS restaurant_name,

        -- Financial attributes
        CAST(
            NULLIF(TRIM(CAST(commission_pct AS VARCHAR(50))), '')
            AS DECIMAL(5,2)
        ) AS commission_pct,

        CAST(
            NULLIF(TRIM(CAST(onboarding_fee AS VARCHAR(50))), '')
            AS DECIMAL(12,2)
        ) AS onboarding_fee,

        -- Contract timeline
        CAST(
            NULLIF(TRIM(CAST(effective_from AS VARCHAR(50))), '')
            AS DATE
        ) AS effective_from,

        CAST(
            NULLIF(TRIM(CAST(effective_to AS VARCHAR(50))), '')
            AS DATE
        ) AS effective_to,

        -- Ingestion metadata
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted
