
WITH orders AS (
    SELECT *
    FROM {{ ref('stg_postgres__orders') }}
),

restaurants AS (
    SELECT *
    FROM {{ ref('stg_postgres__restaurants') }}
)

SELECT
    o.order_id,
    o.restaurant_id,
    o.courier_id,
    o.order_status,
    r.city,
    r.cuisine_type,
    o.placed_at,
    CAST(o.placed_at AS DATE) AS order_date,
    EXTRACT(HOUR FROM o.placed_at) AS order_hour,

    DATEDIFF(
        minute,
        CAST(o.placed_at AS TIMESTAMP),
        CAST(o.preparing_at AS TIMESTAMP)
    ) AS minutes_to_accept,

    DATEDIFF(
        minute,
        CAST(o.preparing_at AS TIMESTAMP),
        CAST(o.picked_up_at AS TIMESTAMP)
    ) AS prep_minutes,

    DATEDIFF(
        minute,
        CAST(o.picked_up_at AS TIMESTAMP),
        CAST(o.delivered_at AS TIMESTAMP)
    ) AS transit_minutes,

    DATEDIFF(
        minute,
        CAST(o.placed_at AS TIMESTAMP),
        CAST(o.delivered_at AS TIMESTAMP)
    ) AS total_minutes,

    r.avg_prep_time_mins AS expected_prep_minutes,

    DATEDIFF(
        minute,
        CAST(o.preparing_at AS TIMESTAMP),
        CAST(o.picked_up_at AS TIMESTAMP)
    ) - r.avg_prep_time_mins AS prep_delay_minutes,

    CASE
        WHEN o.delivered_at IS NOT NULL THEN TRUE
        ELSE FALSE
    END AS is_delivered,

    CASE
        WHEN o.cancelled_at IS NOT NULL THEN TRUE
        ELSE FALSE
    END AS is_cancelled

FROM orders o
LEFT JOIN restaurants r
    ON o.restaurant_id = r.restaurant_id
