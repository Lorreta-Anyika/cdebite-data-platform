import json
import os
import urllib.request
from datetime import datetime, timedelta

try:  # Airflow 3
    from airflow.providers.standard.operators.bash import BashOperator
    from airflow.sdk import DAG
except ImportError:  # Airflow 2
    from airflow.operators.bash import BashOperator

    from airflow import DAG

PROJECT = "/opt/airflow/project"
PY = "/home/airflow/pipeline-venv/bin/python"
DBT = "/home/airflow/pipeline-venv/bin/dbt"
DBT_DIR = f"{PROJECT}/dbt/cdebite_platform"


def notify_failure(context):
    """Runs when a task has used up all its retries."""
    ti = context["task_instance"]
    message = f"CDEBite pipeline failed: {ti.dag_id}.{ti.task_id}"
    print(f"ALERT: {message}")
    url = os.environ.get("ALERT_WEBHOOK_URL")
    if url:
        request = urllib.request.Request(
            url,
            data=json.dumps({"text": message}).encode(),
            headers={"Content-Type": "application/json"},
        )
        urllib.request.urlopen(request, timeout=10)


default_args = {
    "owner": "lorreta",
    "retries": 3,
    "retry_delay": timedelta(minutes=2),
    "on_failure_callback": notify_failure,
}

with DAG(
    dag_id="cdebite_pipeline",
    description="Extract 3 sources to S3, load Redshift, run and test dbt models",
    start_date=datetime(2026, 10, 1),
    schedule="@daily",
    catchup=False,
    default_args=default_args,
    tags=["cdebite"],
) as dag:

    extract_supabase = BashOperator(
        task_id="extract_supabase",
        bash_command=f"cd {PROJECT} && {PY} extract/extract_supabase.py",
    )
    extract_s3 = BashOperator(
        task_id="extract_s3",
        bash_command=f"cd {PROJECT} && {PY} extract/extract_s3.py",
    )
    extract_sheets = BashOperator(
        task_id="extract_sheets",
        bash_command=f"cd {PROJECT} && {PY} extract/extract_sheets.py",
    )
    load_redshift = BashOperator(
        task_id="load_redshift",
        bash_command=f"cd {PROJECT} && {PY} extract/load_redshift.py",
    )
    dbt_run = BashOperator(
        task_id="dbt_run",
        bash_command=f"cd {DBT_DIR} && {DBT} run --target prod --profiles-dir .",
    )
    dbt_test = BashOperator(
        task_id="dbt_test",
        bash_command=f"cd {DBT_DIR} && {DBT} test --target prod --profiles-dir .",
    )

    [extract_supabase, extract_s3, extract_sheets] >> load_redshift >> dbt_run >> dbt_test