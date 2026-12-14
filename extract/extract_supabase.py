import psycopg2
import json
import boto3
import pandas as pd
from datetime import datetime, timezone
import uuid
from pathlib import Path

client = boto3.client("ssm", region_name="eu-central-1")

response = client.get_parameter(
    Name="/production/supabase/database/credentials",
    WithDecryption=True,
)

envelope = response["Parameter"]["Value"]

opened = json.loads(envelope)

conn = psycopg2.connect(
    host=opened["host"],
    port=5432,
    dbname=opened["database_name"],
    user=opened["username"],
    password=opened["password"],
)

cur = conn.cursor()

cur.execute(f"SELECT * FROM cde_capstone_project.couriers")
rows = cur.fetchall()

columns = [col[0] for col in cur.description]

print(columns)
print(len(rows))

df = pd.DataFrame(rows, columns=columns)

batch_id = uuid.uuid4().hex[:8]       # one id for the whole run

df["_source"] = "supabase.couriers"
df["_loaded_at"] = datetime.now(timezone.utc)
df["_batch_id"] = batch_id

print(len(df))
print(df.dtypes)

cur.close()
conn.close()

out_dir = Path("data/raw/supabase/couriers")
out_dir.mkdir(parents=True, exist_ok=True)

out_file = out_dir / "couriers.parquet"
df.to_parquet(out_file, index=False)

df_back = pd.read_parquet(out_file)
print(len(df_back))
print(df_back.dtypes)