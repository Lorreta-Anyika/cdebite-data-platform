import json
import uuid
from datetime import datetime, timezone

import pandas as pd
import psycopg2

from common import RAW_BUCKET, cde_session, save_to_s3

SCHEMA = "cde_capstone_project"
TABLES = ["couriers", "order_items", "orders", "payments", "restaurants", "users"]


def get_connection():
    client = cde_session().client("ssm")
    response = client.get_parameter(
        Name="/production/supabase/database/credentials",
        WithDecryption=True,
    )
    opened = json.loads(response["Parameter"]["Value"])
    return psycopg2.connect(
        host=opened["host"],
        port=5432,
        dbname=opened["database_name"],
        user=opened["username"],
        password=opened["password"],
    )


def extract_table(cur, table, batch_id, loaded_at):
    cur.execute(f"SELECT * FROM {SCHEMA}.{table}")
    rows = cur.fetchall()
    columns = [col[0] for col in cur.description]

    df = pd.DataFrame(rows, columns=columns)
    df["_source"] = f"supabase.{table}"
    df["_loaded_at"] = loaded_at
    df["_batch_id"] = batch_id

    key = f"raw/supabase/{table}/{table}.parquet"
    save_to_s3(df, key)
    print(f"{table}: {len(df)} rows -> s3://{RAW_BUCKET}/{key}")


if __name__ == "__main__":
    batch_id = uuid.uuid4().hex[:8]
    loaded_at = datetime.now(timezone.utc)

    conn = get_connection()
    cur = conn.cursor()

    for table in TABLES:
        extract_table(cur, table, batch_id, loaded_at)

    cur.close()
    conn.close()