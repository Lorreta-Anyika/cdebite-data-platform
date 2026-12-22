import json

import boto3
import psycopg2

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
tables = ["couriers", "order_items", "orders", "payments", "restaurants", "users"]

for table in tables:
    # 1. Count the rows
    cur.execute(f"SELECT COUNT(*) FROM cde_capstone_project.{table}")
    count = cur.fetchone()[0]

    # 2. Get the column names (LIMIT 0 returns no rows, so no personal data)
    cur.execute(f"SELECT * FROM cde_capstone_project.{table} LIMIT 0")
    columns = [col[0] for col in cur.description]

    print(table, count)
    print(columns)

cur.close()
conn.close()