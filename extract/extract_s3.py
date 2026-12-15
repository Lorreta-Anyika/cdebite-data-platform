import io
import re
import uuid
from datetime import datetime, timezone
from pathlib import Path

import boto3
import pandas as pd
import time 
from botocore.exceptions import ReadTimeoutError, ConnectionClosedError
from botocore.config import Config

BUCKET = "cde-capstone-project"
ENTITIES = ["app_events", "driver_gps_pings"]


def list_keys(s3, entity):
    """Return every .parquet key under cdebite/<entity>/"""
    keys = []
    paginator = s3.get_paginator("list_objects_v2")
    for page in paginator.paginate(Bucket=BUCKET, Prefix=f"cdebite/{entity}/"):
        for obj in page.get("Contents", []):
            if obj["Key"].endswith(".parquet"):
                keys.append(obj["Key"])
    return keys

def download_with_retry(s3, key, attempts=3):
    #handles retries
    for attempt in range(1, attempts + 1):
        try:
            obj = s3.get_object(Bucket=BUCKET, Key=key)
            return obj["Body"].read()
        except (ReadTimeoutError, ConnectionClosedError) as e:
            print(f"Attempt {attempt} failed for {key}: {e}")
            if attempt == attempts:
                raise              # give up after the last attempt
            time.sleep(2 * attempt)  # wait a little longer each time

def extract_file(s3, entity, key, batch_id, loaded_at):
    # 1. Read the file
    body = download_with_retry(s3, key)
    df = pd.read_parquet(io.BytesIO(body))

    # 2. Get year, month, day from the path
    match = re.search(r"year=(\d+)/month=(\d+)/day=(\d+)", key)
    year, month, day = (int(x) for x in match.groups())

    # 3. Add the columns
    df["year"] = year
    df["month"] = month
    df["day"] = day
    df["_source"] = f"s3://{BUCKET}/{key}"
    df["_loaded_at"] = loaded_at
    df["_batch_id"] = batch_id

    # 4. Save in the same folder layout
    out_dir = Path(f"data/raw/s3/{entity}/year={year}/month={month:02d}/day={day:02d}")
    out_dir.mkdir(parents=True, exist_ok=True)
    out_file = out_dir / "data.parquet"
    df.to_parquet(out_file, index=False)

    print(f"{entity} {year}-{month:02d}-{day:02d}: {len(df)} rows")


if __name__ == "__main__":
    s3 = boto3.client(
        "s3",
        region_name="eu-central-1",
        config=Config(read_timeout=60, connect_timeout=30),
    )
    batch_id = uuid.uuid4().hex[:8]
    loaded_at = datetime.now(timezone.utc)

    for entity in ENTITIES:
        for key in list_keys(s3, entity):
            extract_file(s3, entity, key, batch_id, loaded_at)