select
    event_name,
    count(*)                    as events,
    count(distinct session_id)  as sessions,
    count(distinct user_id)     as users
from {{ ref('stg_s3__app_events') }}
group by 1
order by sessions desc