WITH source AS (
    SELECT *
    FROM {{ source('postgres', 'orders') }}
),

formatted AS (
    SELECT
        order_id,
        user_id,
        restaurant_id,
        courier_id,

        delivery_latitude,
        delivery_longitude,

        UPPER(TRIM(promo_code)) AS promo_code,
        LOWER(TRIM(order_status)) AS order_status,

        subtotal_amount,
        delivery_fee,
        discount_amount,
        total_amount,

        placed_at,
        preparing_at,
        picked_up_at,
        delivered_at,
        cancelled_at,
        updated_at,
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted