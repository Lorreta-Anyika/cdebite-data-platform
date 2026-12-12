import io

import boto3
import pandas as pd

s3 = boto3.client("s3", region_name="eu-central-1")
key = "cdebite/app_events/year=2026/month=10/day=01/part-000.snappy.parquet"

obj = s3.get_object(Bucket="cde-capstone-project", Key=key)
df = pd.read_parquet(io.BytesIO(obj["Body"].read()))

print("Rows:", len(df))
print("\nColumns and types:")
print(df.dtypes)
print("\nFirst 3 rows:")
print(df.head(3).T)