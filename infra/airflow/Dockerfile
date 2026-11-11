
FROM apache/airflow:3.1.8-python3.11

USER airflow

RUN pip install --no-cache-dir \
    "apache-airflow==3.1.8" \
    boto3 \
    pandas \
    pyarrow \
    deltalake \
    duckdb \
    dbt-duckdb \
    psycopg2-binary

WORKDIR /opt/airflow
