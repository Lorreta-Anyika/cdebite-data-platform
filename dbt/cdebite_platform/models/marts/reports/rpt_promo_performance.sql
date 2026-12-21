select
    promo_code,
    campaign_name,
    discount_type,
    count(*)                                                       as orders_with_promo,
    count(distinct user_id)                                        as distinct_users,
    sum(discount_amount)                                           as total_discount,
    round(avg(subtotal_amount), 2)                                 as avg_subtotal,
    count(distinct case when user_total_orders > 1 then user_id end) as repeat_users,
    round(
        100.0 * count(distinct case when user_total_orders > 1 then user_id end)
        / nullif(count(distinct user_id), 0), 1
    )                                                              as repeat_user_pct
from {{ ref('fct_orders') }}
where has_promo
group by 1, 2, 3