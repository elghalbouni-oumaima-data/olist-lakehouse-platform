
import os
import argparse
from datetime import datetime, timezone
from io import BytesIO

import boto3
import pandas as pd
import pyarrow as pa
from deltalake import write_deltalake

# Configuration du Data Lake
BUCKET = "lakehouse"
ENDPOINT = os.environ["MINIO_ENDPOINT"]

# Correspondance entre les CSV et les tables Bronze
TABLE_MAPPING = {
    "olist_customers_dataset.csv": "customers",
    "olist_geolocation_dataset.csv": "geolocation",
    "olist_order_items_dataset.csv": "order_items",
    "olist_order_payments_dataset.csv": "order_payments",
    "olist_order_reviews_dataset.csv": "order_reviews",
    "olist_orders_dataset.csv": "orders",
    "olist_products_dataset.csv": "products",
    "olist_sellers_dataset.csv": "sellers",
    "product_category_name_translation.csv": "category_translation",
}


STORAGE_OPTIONS = {
    "AWS_ENDPOINT_URL": f"http://{ENDPOINT}",
    "AWS_ACCESS_KEY_ID": os.environ["MINIO_ROOT_USER"],
    "AWS_SECRET_ACCESS_KEY": os.environ["MINIO_ROOT_PASSWORD"],
    "AWS_REGION": "us-east-1",
    "AWS_ALLOW_HTTP": "true",
    "AWS_S3_ALLOW_UNSAFE_RENAME": "true",
}


def csv_to_bronze(filename, table_name):
    """Convertir un CSV Landing en table Delta Bronze."""

    # 1. Connexion MinIO
    s3 = boto3.client(
        "s3",
        endpoint_url=f"http://{ENDPOINT}",
        aws_access_key_id=os.environ["MINIO_ROOT_USER"],
        aws_secret_access_key=os.environ["MINIO_ROOT_PASSWORD"],
        region_name="us-east-1",
    )

    # 2. Lecture du CSV depuis Landing
    response = s3.get_object(
        Bucket=BUCKET,
        Key=f"landing/{filename}"
    )

    df = pd.read_csv(
        BytesIO(response["Body"].read()),
        dtype=str,
        keep_default_na=False
    )

    # 3. Métadonnées d'ingestion
    df["_ingested_at"] = datetime.now(timezone.utc)
    df["_source_file"] = filename

    # 4. Conversion en table Arrow
    arrow_table = pa.Table.from_pandas(
        df,
        preserve_index=False
    )

    # 5. Écriture Delta Lake dans MinIO
    destination = f"s3://{BUCKET}/bronze/{table_name}"

    write_deltalake(
        destination,
        arrow_table,
        mode="overwrite",
        storage_options=STORAGE_OPTIONS
    )

    print(f"Table Bronze créée : {destination}")
    print(f"Nombre de lignes : {len(df)}")



if __name__ == "__main__":

    parser = argparse.ArgumentParser(
        description="Conversion des CSV Olist en tables Bronze Delta"
    )

    parser.add_argument(
        "--file",
        help="Nom du fichier CSV à convertir"
    )

    parser.add_argument(
        "--table",
        help="Nom de la table Bronze"
    )

    parser.add_argument(
        "--all",
        action="store_true",
        help="Convertir les 9 fichiers CSV"
    )

    args = parser.parse_args()

    if args.all:
        # Conversion automatique des 9 fichiers
        for filename, table_name in TABLE_MAPPING.items():
            print(f"\nConversion : {filename} -> {table_name}")

            csv_to_bronze(filename, table_name)

        print("\nLes 9 tables Bronze ont été créées.")

    elif args.file and args.table:
        # Conversion d'un seul fichier
        csv_to_bronze(args.file, args.table)

    else:
        parser.error(
            "Utilise --all ou --file et --table."
        )

