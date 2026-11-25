import os
import subprocess
import tempfile
import zipfile
from pathlib import Path
from datetime import datetime, timezone  # <-- ADDED THIS IMPORT

import boto3
from botocore.config import Config
import pandas as pd
from deltalake import write_deltalake

# Configuration
DATASET = "olistbr/brazilian-ecommerce"
BUCKET = "lakehouse"
PREFIX = "bronze/"

# Map CSV files to clean table names for the Lakehouse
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

def get_minio_client():
    """Créer une connexion à MinIO pour vérifier le bucket."""
    return boto3.client(
        "s3",
        endpoint_url=f"http://{os.environ['MINIO_ENDPOINT']}",
        aws_access_key_id=os.environ["MINIO_ROOT_USER"],
        aws_secret_access_key=os.environ["MINIO_ROOT_PASSWORD"],
        region_name="us-east-1",
        config=Config(signature_version="s3v4"),
    )

def ingest_olist():
    """Télécharger Olist et transférer les 9 CSV dans MinIO en format Delta."""

    s3 = get_minio_client()

    # Vérifier que le bucket existe
    s3.head_bucket(Bucket=BUCKET)
    print("Connexion MinIO réussie.")

    # Configuration de connexion pour delta-rs
    storage_options = {
        "AWS_ACCESS_KEY_ID": os.environ["MINIO_ROOT_USER"],
        "AWS_SECRET_ACCESS_KEY": os.environ["MINIO_ROOT_PASSWORD"],
        "AWS_ENDPOINT_URL": f"http://{os.environ['MINIO_ENDPOINT']}",
        "AWS_ALLOW_HTTP": "true",
        "AWS_S3_ALLOW_UNSAFE_RENAME": "true" # Requis pour écrire sur MinIO
    }

    # Dossier temporaire supprimé après l'ingestion
    with tempfile.TemporaryDirectory() as tmp:
        print("Téléchargement du dataset depuis Kaggle...")

        subprocess.run(
            ["kaggle", "datasets", "download", "-d", DATASET, "-p", tmp],
            check=True,
        )

        archives = list(Path(tmp).glob("*.zip"))
        if len(archives) != 1:
            raise RuntimeError("Archive Kaggle introuvable ou ambiguë.")

        with zipfile.ZipFile(archives[0]) as archive:
            csv_files = {
                Path(name).name: name
                for name in archive.namelist()
                if name.lower().endswith(".csv")
            }

            # Vérifier les fichiers attendus
            if set(csv_files) != set(TABLE_MAPPING.keys()):
                missing = set(TABLE_MAPPING.keys()) - set(csv_files)
                raise ValueError(f"Fichiers manquants : {missing}")

            print("Les 9 fichiers CSV sont présents. Début de la conversion Delta...")

            # Extraction et conversion en Delta Lake
            for filename, table_name in TABLE_MAPPING.items():
                print(f"Traitement de {filename} -> Table Delta: {table_name}...")
                
                # 1. Extraire le CSV vers le dossier temporaire
                archive.extract(csv_files[filename], tmp)
                csv_path = Path(tmp) / csv_files[filename]
                s3.put_object(
                   Bucket=BUCKET,
                   Key=f"landing/{filename}",
                   Body=csv_path.read_bytes()
                )
                print(f"CSV Landing créé : landing/{filename}")
                # 2. Lire le CSV avec Pandas (dtype=str pour éviter les erreurs de typage)
                df = pd.read_csv(csv_path, dtype=str)

                # ==========================================
                # 3. AJOUT DES COLONNES DE TRAÇABILITÉ (LINEAGE)
                # ==========================================
                df["_ingested_at"] = datetime.now(timezone.utc)
                df["_source_file"] = filename
                # ==========================================

                # 4. Définir l'emplacement de la table Delta dans MinIO
                delta_table_path = f"s3://{BUCKET}/{PREFIX}{table_name}"

                # 5. Écrire en tant que table Delta
                write_deltalake(
                    delta_table_path,
                    df,
                    mode="overwrite",
                    schema_mode="overwrite",
                    storage_options=storage_options
                )
                print(f"✅ Table Delta créée : {delta_table_path}")

    print("Ingestion terminée : Data Lakehouse prêt pour DuckDB !")

if __name__ == "__main__":
    ingest_olist()