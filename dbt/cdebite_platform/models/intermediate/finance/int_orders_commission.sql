with orders as (
    select * from {{ ref('stg_postgres__orders') }}
),

contracts as (
    select * from {{ ref('stg_google_sheets__restaurant_commission_contracts') }}
)

select
    o.order_id,
    o.restaurant_id,
    o.placed_at,
    o.subtotal_amount,
    c.contract_id,
    c.commission_pct,
    round(o.subtotal_amount * c.commission_pct / 100, 2) as commission_amount
from orders o
left join contracts c
    on o.restaurant_id = c.restaurant_id
    and cast(o.placed_at as date) between c.effective_from and c.effective_to