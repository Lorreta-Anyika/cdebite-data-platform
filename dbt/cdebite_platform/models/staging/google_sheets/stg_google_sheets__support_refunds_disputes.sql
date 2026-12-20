
WITH source AS (
    SELECT *
    FROM {{ source('google_sheets', 'support_refunds_disputes') }}
),

formatted AS (
    SELECT
        -- Identifiers
        TRIM(CAST(ticket_id AS VARCHAR(100))) AS ticket_id,

        LOWER(
            REPLACE(
                TRIM(CAST(order_id AS VARCHAR(150))),
                '#',
                ''
            )
        ) AS order_id,

        -- Descriptive attributes
        LOWER(TRIM(CAST(reason AS VARCHAR(100)))) AS reason,
        LOWER(TRIM(CAST(status AS VARCHAR(100)))) AS status,

        -- Financial attributes
        CAST(
            NULLIF(TRIM(CAST(refund_amount AS VARCHAR(50))), '')
            AS DECIMAL(12,2)
        ) AS refund_amount,

        -- Ticket timestamp
        CAST(
            NULLIF(TRIM(CAST(created_at AS VARCHAR(50))), '')
            AS TIMESTAMP
        ) AS created_at,

        -- Ingestion metadata
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted
