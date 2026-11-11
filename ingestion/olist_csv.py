
import os
import subprocess
import tempfile
import zipfile
from pathlib import Path

import boto3
from botocore.config import Config

# Configuration
DATASET = "olistbr/brazilian-ecommerce"
BUCKET = "lakehouse"
PREFIX = "landing/"

EXPECTED_FILES = {
    "olist_customers_dataset.csv",
    "olist_geolocation_dataset.csv",
    "olist_order_items_dataset.csv",
    "olist_order_payments_dataset.csv",
    "olist_order_reviews_dataset.csv",
    "olist_orders_dataset.csv",
    "olist_products_dataset.csv",
    "olist_sellers_dataset.csv",
    "product_category_name_translation.csv",
}


def get_minio_client():
    """Créer une connexion à MinIO."""
    return boto3.client(
        "s3",
        endpoint_url=f"http://{os.environ['MINIO_ENDPOINT']}",
        aws_access_key_id=os.environ["MINIO_ROOT_USER"],
        aws_secret_access_key=os.environ["MINIO_ROOT_PASSWORD"],
        region_name="us-east-1",
        config=Config(signature_version="s3v4"),
    )


def ingest_olist():
    """Télécharger Olist et transférer les 9 CSV dans MinIO."""

    s3 = get_minio_client()

    # Vérifier que le bucket existe
    s3.head_bucket(Bucket=BUCKET)
    print("Connexion MinIO réussie.")

    # Dossier temporaire supprimé après l'ingestion
    with tempfile.TemporaryDirectory() as tmp:
        print("Téléchargement du dataset depuis Kaggle...")

        subprocess.run(
            [
                "kaggle", "datasets", "download",
                "-d", DATASET,
                "-p", tmp,
            ],
            check=True,
        )

        archives = list(Path(tmp).glob("*.zip"))

        if len(archives) != 1:
            raise RuntimeError(
                "Archive Kaggle introuvable ou ambiguë."
            )

        with zipfile.ZipFile(archives[0]) as archive:
            csv_files = {
                Path(name).name: name
                for name in archive.namelist()
                if name.lower().endswith(".csv")
            }

            # Vérifier les 9 fichiers attendus
            if set(csv_files) != EXPECTED_FILES:
                missing = EXPECTED_FILES - set(csv_files)
                extra = set(csv_files) - EXPECTED_FILES

                raise ValueError(
                    f"Fichiers manquants : {missing}\n"
                    f"Fichiers supplémentaires : {extra}"
                )

            print("Les 9 fichiers CSV sont présents.")

            # Transfert des fichiers vers MinIO
            for filename in sorted(EXPECTED_FILES):
                object_key = f"{PREFIX}{filename}"

                with archive.open(csv_files[filename]) as source:
                    s3.upload_fileobj(
                        source,
                        BUCKET,
                        object_key,
                    )

                print(f"Transféré : {object_key}")

    print("Ingestion terminée : 9 fichiers dans MinIO.")


if __name__ == "__main__":
    ingest_olist()
