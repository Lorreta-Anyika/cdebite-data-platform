FROM apache/airflow:3.4.1

COPY requirements-pipeline.txt /tmp/requirements-pipeline.txt
RUN python -m venv /home/airflow/pipeline-venv \
 && /home/airflow/pipeline-venv/bin/pip install --no-cache-dir -r /tmp/requirements-pipeline.txt

COPY --chown=airflow:root airflow/dags/ /opt/airflow/dags/
COPY --chown=airflow:root extract/ /opt/airflow/project/extract/
COPY --chown=airflow:root dbt/cdebite_platform/ /opt/airflow/project/dbt/cdebite_platform/
