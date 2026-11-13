
import os
import argparse

import duckdb
from deltalake import write_deltalake, DeltaTable

# Les quatre tables Staging de Salma
EXPECTED_ROWS = {
    "customers": 99441,
    "geolocation": 738332,
    "order_items": 112650,
    "order_payments": 103886,
}

BUCKET = "lakehouse"


def publish(table_name):
    # Connexion à la base utilisée par dbt
    con = duckdb.connect(os.environ["DUCKDB_PATH"])

    try:
        # Accès aux tables Delta de Bronze
        con.execute("INSTALL AND LOAD httpfs")
        con.execute("INSTALL AND LOAD delta")

        con.execute("""
            CREATE SECRET minio_secret (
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

        # Retrouver le schéma créé par dbt
        matches = con.execute("""
            SELECT table_schema
            FROM information_schema.tables
            WHERE table_name = ?
              AND table_schema NOT IN (
                  'information_schema', 'pg_catalog'
              )
        """, [model_name]).fetchall()

        if len(matches) != 1:
            raise RuntimeError(
                f"Modèle {model_name} introuvable ou ambigu : {matches}"
            )

        schema = matches[0][0]
        relation = f'"{schema}"."{model_name}"'

        print(f"Lecture DuckDB : {relation}")

        # Lire les données nettoyées par dbt
        arrow_table = con.execute(
            f"SELECT * FROM {relation}"
        ).to_arrow_table()

        total = arrow_table.num_rows

        # Vérifier le volume avant publication
        if total != EXPECTED_ROWS[table_name]:
            raise ValueError(
                f"{table_name}: {total} lignes, "
                f"attendu {EXPECTED_ROWS[table_name]}"
            )

        # Configuration MinIO pour delta-rs
        storage_options = {
            "AWS_ACCESS_KEY_ID": os.environ["MINIO_ROOT_USER"],
            "AWS_SECRET_ACCESS_KEY": os.environ["MINIO_ROOT_PASSWORD"],
            "AWS_ENDPOINT_URL": (
                f"http://{os.environ['MINIO_ENDPOINT']}"
            ),
            "AWS_REGION": "us-east-1",
            "AWS_ALLOW_HTTP": "true",
            "AWS_S3_ALLOW_UNSAFE_RENAME": "true",
        }

        # Destination Silver
        destination = (
            f"s3://{BUCKET}/silver/staging/{table_name}"
        )

        # Publier au format Delta Lake
        write_deltalake(
            destination,
            arrow_table,
            mode="overwrite",
            storage_options=storage_options
        )

        # Vérifier que la table Delta est lisible
        delta = DeltaTable(
            destination,
            storage_options=storage_options
        )

        published_rows = delta.to_pyarrow_table().num_rows

        if published_rows != total:
            raise RuntimeError("Nombre de lignes incohérent !")

        print(f"Publication réussie : {destination}")
        print(f"Lignes : {published_rows}")
        print(f"Version Delta : {delta.version()}")

    finally:
        con.close()


if __name__ == "__main__":
    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--table",
        choices=list(EXPECTED_ROWS),
        required=True
    )

    args = parser.parse_args()
    publish(args.table)

