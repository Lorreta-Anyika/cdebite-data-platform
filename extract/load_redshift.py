import io
import os
import sys

import psycopg2
import pyarrow as pa
import pyarrow.parquet as pq

from common import RAW_BUCKET, mine_session

SCHEMA = "raw_data"
ROLE_NAME = "cdebite-redshift-s3-role"

# table name: (folder in the raw bucket, expected row count or None)
DATASETS = {
    "couriers": ("raw/supabase/couriers/", 150),
    "order_items": ("raw/supabase/order_items/", 38754),
    "orders": ("raw/supabase/orders/", 15500),
    "payments": ("raw/supabase/payments/", 17327),
    "restaurants": ("raw/supabase/restaurants/", 120),
    "users": ("raw/supabase/users/", 2000),
    "app_events": ("raw/s3/app_events/", None),
    "driver_gps_pings": ("raw/s3/driver_gps_pings/", None),
    "courier_shifts_incentives": ("raw/sheets/courier_shifts_incentives/", 3472),
    "marketing_campaigns_promos": ("raw/sheets/marketing_campaigns_promos/", 5),
    "restuarant_commission_contracts": ("raw/sheets/restuarant_commission_contracts/", 240),
    "support_refunds_disputes": ("raw/sheets/support_refunds_disputes/", 662),
}


def redshift_type(t):
    """Translate a Parquet column type into a Redshift column type."""
    if pa.types.is_timestamp(t):
        return "TIMESTAMPTZ" if t.tz else "TIMESTAMP"
    if pa.types.is_date(t):
        return "DATE"
    if pa.types.is_boolean(t):
        return "BOOLEAN"
    if pa.types.is_int8(t) or pa.types.is_int16(t):
        return "SMALLINT"
    if pa.types.is_int32(t):
        return "INTEGER"
    if pa.types.is_int64(t):
        return "BIGINT"
    if pa.types.is_float32(t):
        return "REAL"
    if pa.types.is_float64(t):
        return "DOUBLE PRECISION"
    if pa.types.is_decimal(t):
        return f"DECIMAL({t.precision},{t.scale})"
    return "VARCHAR(4096)"  # text and anything else


def read_parquet_schema(s3, prefix):
    """Open the first file in a folder and read its column layout."""
    listing = s3.list_objects_v2(Bucket=RAW_BUCKET, Prefix=prefix, MaxKeys=1)
    key = listing["Contents"][0]["Key"]
    body = s3.get_object(Bucket=RAW_BUCKET, Key=key)["Body"].read()
    return pq.read_schema(io.BytesIO(body))


def load_table(cur, s3, role_arn, table, prefix):
    schema = read_parquet_schema(s3, prefix)
    columns = ",\n    ".join(
        f'"{name}" {redshift_type(t)}' for name, t in zip(schema.names, schema.types)
    )

    cur.execute(f"CREATE TABLE IF NOT EXISTS {SCHEMA}.{table} (\n    {columns}\n)")
    cur.execute(f"DELETE FROM {SCHEMA}.{table}")
    cur.execute(
        f"COPY {SCHEMA}.{table} "
        f"FROM 's3://{RAW_BUCKET}/{prefix}' "
        f"IAM_ROLE '{role_arn}' "
        f"FORMAT AS PARQUET"
    )
    cur.execute(f"SELECT COUNT(*) FROM {SCHEMA}.{table}")
    return cur.fetchone()[0]


if __name__ == "__main__":
    wanted = sys.argv[1:] or list(DATASETS)  # e.g. python extract/load_redshift.py couriers

    session = mine_session()
    s3 = session.client("s3")
    role_arn = session.client("iam").get_role(RoleName=ROLE_NAME)["Role"]["Arn"]

    conn = psycopg2.connect(
        host=os.environ["REDSHIFT_HOST"],
        port=5439,
        dbname="cdebite",
        user="cdeadmin",
        password=os.environ["REDSHIFT_PASSWORD"],
        sslmode="require",
    )
    cur = conn.cursor()
    cur.execute(f"CREATE SCHEMA IF NOT EXISTS {SCHEMA}")
    conn.commit()

    for table in wanted:
        prefix, expected = DATASETS[table]
        count = load_table(cur, s3, role_arn, table, prefix)
        conn.commit()  # save this table's load
        if expected is None:
            status = "(no fixed target)"
        elif count == expected:
            status = "OK"
        else:
            status = f"MISMATCH, expected {expected}"
        print(f"{table}: {count} rows {status}")

    cur.close()
    conn.close()