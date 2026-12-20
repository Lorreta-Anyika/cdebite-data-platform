WITH source AS (
    SELECT *
    FROM {{ source('postgres', 'users') }}
),

formatted AS (
    SELECT
        user_id,

        TRIM(full_name) AS full_name,
        LOWER(TRIM(email)) AS email,

        phone_number AS raw_phone_number,
        TRIM(phone_number) AS phone_number,

        LOWER(TRIM(city)) AS city,
        signup_at,
        LOWER(TRIM(account_status)) AS account_status,
        updated_at,
        _loaded_at,
        _batch_id

    FROM source
)

SELECT *
FROM formatted