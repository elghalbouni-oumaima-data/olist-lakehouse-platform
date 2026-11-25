"""
Silver Layer Publisher (Staging)

Description:
    This script reads the cleaned and standardized staging models from the local 
    DuckDB database (which were built by dbt) and publishes them to the MinIO 
    Data Lake as ACID-compliant Delta Tables in the Silver layer.

    It enforces strict data quality by comparing the actual row count of each 
    table against a pre-defined expected row count before publishing. It also 
    performs a post-write verification to ensure the Delta table was written 
    successfully without data loss.

How to run:
    1. Ensure you are inside the dbt Docker container:
       $ docker exec -it olist-lakehouse-dbt-1 bash
    
    2. Navigate to the scripts directory (if not already there):
       $ cd /app/transform/scripts
    
    3. Execute the script:
       $ python publish_staging.py
"""

import os
import duckdb
from deltalake import write_deltalake, DeltaTable

# Expected row counts for data quality validation
EXPECTED_ROWS = {
    "customers": 99441,
    "geolocation": 738332,
    "order_items": 112650,
    "order_payments": 103886,
    "order_reviews": 99224, 
    "orders": 99441,        
    "products": 32951,     
    "sellers": 3095,        
    "category_translation": 71, 
}

BUCKET = "lakehouse"


def publish(table_name):
    print(f"\n--- Publishing stg_{table_name} ---")
    
    # Connect to the DuckDB database used by dbt (read_only to prevent locks)
    con = duckdb.connect(os.environ["DUCKDB_PATH"], read_only=True)

    try:
        # Load necessary extensions to access MinIO
        con.execute("INSTALL AND LOAD httpfs")
        con.execute("INSTALL AND LOAD delta")

        # Configure MinIO credentials securely
        con.execute("""
            CREATE TEMP SECRET minio_secret (
                TYPE S3,
                PROVIDER CONFIG,
                KEY_ID ?,
                SECRET ?,
                REGION 'us-east-1',
                ENDPOINT ?,
                URL_STYLE 'path',
                USE_SSL false
            )
        """, [
            os.environ["MINIO_ROOT_USER"],
            os.environ["MINIO_ROOT_PASSWORD"],
            os.environ["MINIO_ENDPOINT"]
        ])

        model_name = f"stg_{table_name}"

        # Dynamically find the schema created by dbt
        matches = con.execute("""
            SELECT table_schema
            FROM information_schema.tables
            WHERE table_name = ?
              AND table_schema NOT IN ('information_schema', 'pg_catalog')
        """, [model_name]).fetchall()

        if len(matches) != 1:
            raise RuntimeError(f"Model {model_name} not found or ambiguous: {matches}")

        schema = matches[0][0]
        relation = f'"{schema}"."{model_name}"'

        print(f"Reading from DuckDB: {relation}")

        # Read the cleaned data from dbt
        arrow_table = con.execute(f"SELECT * FROM {relation}").to_arrow_table()
        total = arrow_table.num_rows

        # Validate row count before publishing (only if expected value is not None)
        expected = EXPECTED_ROWS[table_name]
        if expected is not None and total != expected:
            raise ValueError(f"{table_name}: {total} rows, expected {expected}")

    finally:
        con.close()

    # Configure MinIO for delta-rs
    storage_options = {
        "AWS_ACCESS_KEY_ID": os.environ["MINIO_ROOT_USER"],
        "AWS_SECRET_ACCESS_KEY": os.environ["MINIO_ROOT_PASSWORD"],
        "AWS_ENDPOINT_URL": f"http://{os.environ['MINIO_ENDPOINT']}",
        "AWS_REGION": "us-east-1",
        "AWS_ALLOW_HTTP": "true",
        "AWS_S3_ALLOW_UNSAFE_RENAME": "true",
    }

    # Destination path in the Silver layer
    destination = f"s3://{BUCKET}/silver/staging/{table_name}"

    # Publish as Delta Lake format
    write_deltalake(
        destination,
        arrow_table,
        mode="overwrite",
        schema_mode="overwrite",
        storage_options=storage_options
    )

    # Verify the Delta table is readable and matches the row count
    delta = DeltaTable(destination, storage_options=storage_options)
    published_rows = delta.to_pyarrow_table().num_rows

    if published_rows != total:
        raise RuntimeError("Inconsistent row count after write!")

    print(f"✅ Successfully published: {destination} ({published_rows} rows)")


if __name__ == "__main__":
    print("🚀 Starting publication of ALL staging tables...")
    
    # Loop through all tables defined in the dictionary
    for table in EXPECTED_ROWS.keys():
        publish(table)
        
    print("\n🎉 All staging tables published successfully!")