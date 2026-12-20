with source as (
    select * from {{ source('s3', 'driver_gps_pings') }}
),

ranked as (
    select
        *,
        row_number() over (
            partition by ping_id
            order by received_at desc, _loaded_at desc
        ) as row_num
    from source
),

deduplicated as (
    select * from ranked
    where row_num = 1
),

formatted as (
    select
        ping_id,
        courier_id,
        order_id,
        ping_timestamp,
        received_at,
        latitude,
        longitude,
        speed_kmh,
        heading_deg,
        accuracy_m,
        lower(trim(courier_status)) as courier_status,
        battery_pct,
        year,
        month,
        day,
        _loaded_at,
        _batch_id
    from deduplicated
)

select * from formatted