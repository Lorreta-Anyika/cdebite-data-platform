WITH source AS (
    SELECT *
    FROM {{ source('postgres', 'payments') }}
),

formatted AS (
    SELECT
        payment_id,
        order_id,

        LOWER(TRIM(payment_method)) AS payment_method,
        LOWER(TRIM(payment_status)) AS payment_status,

        amount,
        UPPER(TRIM(currency)) AS currency,

        TRIM(provider_txn_ref) AS provider_txn_ref,
        attempt_number,

        created_at,
        updated_at,
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted