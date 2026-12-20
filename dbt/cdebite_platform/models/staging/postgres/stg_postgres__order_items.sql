WITH source AS (
    SELECT *
    FROM {{ source('postgres', 'order_items') }}
),

formatted AS (
    SELECT
        order_item_id,
        order_id,
        TRIM(item_name) AS item_name,
        LOWER(TRIM(item_category)) AS item_category,
        quantity,
        unit_price,
        line_total,
        created_at,
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted