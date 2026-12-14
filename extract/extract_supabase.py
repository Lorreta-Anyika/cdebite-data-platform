import json
import uuid
from datetime import datetime, timezone
from pathlib import Path

import boto3
import pandas as pd
import psycopg2

SCHEMA = "cde_capstone_project"
TABLES = ["couriers", "order_items", "orders", "payments", "restaurants", "users"]


def get_connection():
    client = boto3.client("ssm", region_name="eu-central-1")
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

    out_dir = Path(f"data/raw/supabase/{table}")
    out_dir.mkdir(parents=True, exist_ok=True)
    out_file = out_dir / f"{table}.parquet"
    df.to_parquet(out_file, index=False)

    print(f"{table}: {len(df)} rows -> {out_file}")


if __name__ == "__main__":
    batch_id = uuid.uuid4().hex[:8]
    loaded_at = datetime.now(timezone.utc)

    conn = get_connection()
    cur = conn.cursor()

    for table in TABLES:
        extract_table(cur, table, batch_id, loaded_at)

    cur.close()
    conn.close()