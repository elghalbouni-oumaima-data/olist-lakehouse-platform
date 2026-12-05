
FROM apache/airflow:3.1.8-python3.11

USER airflow

# Dépendances nécessaires aux tâches Airflow
# RUN pip install --no-cache-dir \
#     "apache-airflow==3.1.8" \
#     boto3 \
#     pandas \
#     pyarrow \
#     deltalake \
#     duckdb \
#     psycopg2-binary \
#     kaggle
RUN pip install --no-cache-dir \
    apache-airflow==3.1.8 \
    boto3 \
    pandas \
    pyarrow \
    deltalake \
    duckdb \
    dbt-core \
    "dbt-duckdb<1.10.1" \
    kaggle \
    sqlalchemy \
    psycopg2-binary

# Environnement isolé pour dbt
RUN python -m venv /home/airflow/dbt-venv && \
    /home/airflow/dbt-venv/bin/pip install --no-cache-dir \
    "dbt-core==1.12.6" \
    "dbt-duckdb==1.11.1"

WORKDIR /opt/airflow
