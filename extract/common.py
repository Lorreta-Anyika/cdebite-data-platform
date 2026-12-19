import io

import boto3

REGION = "eu-central-1"
RAW_BUCKET = "cdebite-raw-lorreta"


def cde_session():
    """CDE's account: source data and the Supabase password (read only)."""
    return boto3.Session(profile_name="cde", region_name=REGION)


def mine_session():
    """my account: the raw bucket (where data is written)."""
    return boto3.Session(profile_name="mine", region_name=REGION)


def save_to_s3(df, key):
    """Save a DataFrame as Parquet straight into the raw bucket."""
    buffer = io.BytesIO()
    df.to_parquet(buffer, index=False)
    s3 = mine_session().client("s3")
    s3.put_object(Bucket=RAW_BUCKET, Key=key, Body=buffer.getvalue())

    def check_not_empty(df, name):
        """Stop the run instead of overwriting good raw data with nothing."""
        if df.empty:
            raise ValueError(f"{name} returned no rows. Not overwriting raw data.")