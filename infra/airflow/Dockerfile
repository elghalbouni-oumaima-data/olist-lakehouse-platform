FROM apache/airflow:3.1.8-python3.11

USER airflow

# On installe tout dans l'environnement global avec des versions compatibles
RUN pip install --no-cache-dir \
    apache-airflow==3.1.8 \
    boto3 \
    pandas \
    pyarrow \
    deltalake \
    duckdb \
    "dbt-core==1.8.7" \
    "dbt-duckdb==1.10.0" \
    kaggle \
    sqlalchemy \
    psycopg2-binary

WORKDIR /opt/airflow