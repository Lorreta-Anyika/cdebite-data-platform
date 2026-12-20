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
        LOWER(TRIM(CAST(promo_code AS VARCHAR(100)))) AS promo_code,
        LOWER(TRIM(CAST(target_city AS VARCHAR(100)))) AS target_city,
        LOWER(TRIM(CAST(discount_type AS VARCHAR(100)))) AS discount_type,

        -- Financial attributes
        CAST(discount_value AS DECIMAL(12,2)) AS discount_value,
        CAST(min_order_subtotal AS DECIMAL(12,2)) AS min_order_subtotal,

        -- Campaign dates
        CAST(start_date AS DATE) AS start_date,
        CAST(end_date AS DATE) AS end_date,

        -- Ingestion metadata
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted