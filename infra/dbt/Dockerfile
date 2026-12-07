FROM python:3.11-slim

RUN apt-get update && \
    apt-get install -y --no-install-recommends git && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

RUN pip install --no-cache-dir \
    "dbt-core==1.8.7" \
    "dbt-duckdb==1.10.0" \
    duckdb \
    pandas \
    pyarrow \
    boto3 \
    deltalake \
    sqlalchemy \
    psycopg2-binary

CMD ["sleep", "infinity"]