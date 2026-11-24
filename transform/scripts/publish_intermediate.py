"""
Silver Layer Publisher (Intermediate)

Description:
    This script reads the enriched and aggregated intermediate models from the 
    local DuckDB database (built by dbt) and publishes them to the MinIO Data Lake 
    as ACID-compliant Delta Tables in the Silver layer.

    Unlike the staging publisher, this script does not enforce a hardcoded row count.
    Instead, it dynamically checks that the models are not empty before writing. 
    It also performs a post-write verification to ensure the Delta table was 
    written successfully without data loss.

How to run:
    1. Ensure you are inside the dbt Docker container:
       $ docker exec -it olist-lakehouse-dbt-1 bash
    
    2. Navigate to the scripts directory (if not already there):
       $ cd /app/transform/scripts
    
    3. Execute the script:
       $ python publish_intermediate.py
"""

import os
import duckdb
from deltalake import write_deltalake, DeltaTable

# Mapping of user-friendly names to their exact dbt model names
TABLE_MAPPING = {
    "order_items_aggregated": "int_order_items_aggregated",
    "order_payments_aggregated": "int_order_payments_aggregated",
    "geolocation_by_zip": "int_geolocation_by_zip",
    "order_reviews": "int_order_reviews",
    "orders": "int_orders",
    "products": "int_products",
    "sellers": "int_sellers",
}

BUCKET = "lakehouse"


def publish(table_name):
    print(f"\n--- Publishing {TABLE_MAPPING[table_name]} ---")

    # 1. Connect to the DuckDB database used by dbt (read_only to prevent locks)
    con = duckdb.connect(os.environ["DUCKDB_PATH"], read_only=True)

    try:
        # 2. Load necessary extensions
        con.execute("INSTALL AND LOAD httpfs")
        con.execute("INSTALL AND LOAD delta")

        # 3. Configure MinIO access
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

        # 4. Identify the Intermediate model
        model_name = TABLE_MAPPING[table_name]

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

        # 5. Read the Intermediate results
        arrow_table = con.execute(f"SELECT * FROM {relation}").to_arrow_table()
        total = arrow_table.num_rows
        print(f"Rows to publish: {total}")

        if total == 0:
            raise ValueError(f"Table {model_name} is empty.")

    finally:
        con.close()

    # 6. Configure Delta Lake for MinIO
    storage_options = {
        "AWS_ACCESS_KEY_ID": os.environ["MINIO_ROOT_USER"],
        "AWS_SECRET_ACCESS_KEY": os.environ["MINIO_ROOT_PASSWORD"],
        "AWS_ENDPOINT_URL": f"http://{os.environ['MINIO_ENDPOINT']}",
        "AWS_REGION": "us-east-1",
        "AWS_ALLOW_HTTP": "true",
        "AWS_S3_ALLOW_UNSAFE_RENAME": "true",
    }

    # 7. Define the Silver destination
    destination = f"s3://{BUCKET}/silver/intermediate/{table_name}"

    # 8. Write results in Delta Lake format
    write_deltalake(
        destination,
        arrow_table,
        mode="overwrite",
        schema_mode="overwrite",
        storage_options=storage_options
    )

    # 9. Verify the published table is readable
    delta = DeltaTable(destination, storage_options=storage_options)
    published_rows = delta.to_pyarrow_table().num_rows

    if published_rows != total:
        raise RuntimeError(f"Inconsistent row count: {total} expected, {published_rows} published.")

    print(f"✅ Successfully published: {destination}")
    print(f"Rows: {published_rows}")
    print(f"Delta Version: {delta.version()}")


if __name__ == "__main__":
    print("🚀 Starting Silver publication for all models...")
    
    # Loop over all tables defined in the dictionary
    for table_key in TABLE_MAPPING.keys():
        publish(table_key)
        
    print("\n🎉 All intermediate tables published successfully to MinIO!")