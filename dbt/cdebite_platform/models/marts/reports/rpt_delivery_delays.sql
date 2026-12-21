select
    city,
    cuisine_type,
    order_hour,
    count(*)                                              as orders,
    sum(case when is_cancelled then 1 else 0 end)         as cancelled_orders,
    round(avg(prep_minutes), 1)                           as avg_prep_minutes,
    round(avg(transit_minutes), 1)                        as avg_transit_minutes,
    round(avg(total_minutes), 1)                          as avg_total_minutes,
    round(avg(prep_delay_minutes), 1)                     as avg_prep_delay_minutes
from {{ ref('int_orders_timings') }}
group by 1, 2, 3