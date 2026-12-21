select
    user_id,
    full_name,
    email,
    phone_number,
    city,
    signup_at,
    account_status
from {{ ref('stg_postgres__users') }}