with payments as (
    select * 
    from {{ ref('stg_postgres__payments') }}
),

ranked as (
    select
        *,
        count(*) over (
            partition by order_id
        ) as payment_attempts,

        row_number() over (
            partition by order_id
            order by
                case 
                    when payment_status = 'succeeded' then 1
                    else 0
                end desc,
                attempt_number desc,
                created_at desc
        ) as row_num

    from payments
)

select
    payment_id,
    order_id,
    payment_method,
    payment_status,
    amount,
    currency,
    attempt_number,
    payment_attempts,
    case 
        when payment_status = 'succeeded' then true
        else false
    end as is_successful,
    created_at

from ranked
where row_num = 1