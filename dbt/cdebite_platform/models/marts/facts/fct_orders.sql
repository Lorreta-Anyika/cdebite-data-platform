with orders as (
    select * from {{ ref('stg_postgres__orders') }}
),

payments as (
    select order_id, payment_method, payment_status, is_successful, payment_attempts
    from {{ ref('int_payments_final') }}
),

commission as (
    select order_id, contract_id, commission_pct, commission_amount
    from {{ ref('int_orders_commission') }}
),

timings as (
    select
        order_id, order_date, order_hour,
        minutes_to_accept, prep_minutes, transit_minutes, total_minutes,
        prep_delay_minutes, is_delivered, is_cancelled
    from {{ ref('int_orders_timings') }}
),

refunds as (
    select
        order_id,
        sum(refund_amount) as refund_amount,
        count(*)           as refund_tickets
    from {{ ref('stg_google_sheets__support_refunds_disputes') }}
    where status = 'approved'
    group by order_id
),

promos as (
    select
        promo_code,
        max(campaign_name) as campaign_name,
        max(discount_type) as discount_type
    from {{ ref('stg_google_sheets__marketing_campaigns_promos') }}
    group by promo_code
)

select
    o.order_id,
    o.user_id,
    o.restaurant_id,
    o.courier_id,
    o.order_status,
    o.placed_at,
    t.order_date,
    t.order_hour,

    o.subtotal_amount,
    o.delivery_fee,
    o.discount_amount,
    o.total_amount,

    o.promo_code,
    (o.promo_code is not null and o.promo_code <> '')  as has_promo,
    pr.campaign_name,
    pr.discount_type,

    p.payment_method,
    p.payment_status,
    p.payment_attempts,
    coalesce(p.is_successful, false)                   as is_paid,

    c.commission_pct,
    c.commission_amount,
    coalesce(r.refund_amount, 0)                       as refund_amount,
    coalesce(r.refund_tickets, 0)                      as refund_tickets,

    t.prep_minutes,
    t.transit_minutes,
    t.total_minutes,
    t.prep_delay_minutes,
    t.is_delivered,
    t.is_cancelled,

    case
        when t.is_delivered and coalesce(p.is_successful, false)
        then c.commission_amount + o.delivery_fee - o.discount_amount - coalesce(r.refund_amount, 0)
    end as net_contribution_margin_before_courier_cost,

    row_number() over (partition by o.user_id order by o.placed_at) as user_order_number,
    count(*)     over (partition by o.user_id)                      as user_total_orders
from orders o
left join payments   p  on o.order_id = p.order_id
left join commission c  on o.order_id = c.order_id
left join timings    t  on o.order_id = t.order_id
left join refunds    r  on o.order_id = r.order_id
left join promos     pr on o.promo_code = pr.promo_code