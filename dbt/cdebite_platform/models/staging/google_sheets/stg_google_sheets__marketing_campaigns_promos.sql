
WITH source AS (
    SELECT *
    FROM {{ source('google_sheets', 'marketing_campaigns_promos') }}
),

formatted AS (
    SELECT
        -- Identifiers
        TRIM(CAST(campaign_promo_id AS VARCHAR(100))) AS campaign_promo_id,

        -- Descriptive attributes
        TRIM(CAST(campaign_name AS VARCHAR(255))) AS campaign_name,
        UPPER(TRIM(CAST(promo_code AS VARCHAR(100)))) AS promo_code,
        LOWER(TRIM(CAST(discount_type AS VARCHAR(100)))) AS discount_type,
        LOWER(TRIM(CAST(target_city AS VARCHAR(100)))) AS target_city,

        -- Financial attributes
        CAST(
            NULLIF(TRIM(CAST(discount_value AS VARCHAR(50))), '')
            AS DECIMAL(12,2)
        ) AS discount_value,

        CAST(
            NULLIF(TRIM(CAST(min_order_subtotal AS VARCHAR(50))), '')
            AS DECIMAL(12,2)
        ) AS min_order_subtotal,

        -- Campaign dates
        CAST(
            NULLIF(TRIM(CAST(start_date AS VARCHAR(50))), '')
            AS DATE
        ) AS start_date,

        CAST(
            NULLIF(TRIM(CAST(end_date AS VARCHAR(50))), '')
            AS DATE
        ) AS end_date,

        -- Ingestion metadata
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted
