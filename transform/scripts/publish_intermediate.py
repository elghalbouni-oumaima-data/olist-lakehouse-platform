
import os
import argparse

import duckdb
from deltalake import write_deltalake, DeltaTable

# Les trois modèles Intermediate de Salma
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

    # 1. Connexion à la base DuckDB utilisée par dbt
    con = duckdb.connect(os.environ["DUCKDB_PATH"], read_only=True)

    try:
        # 2. Charger les extensions nécessaires
        con.execute("INSTALL AND LOAD httpfs")
        con.execute("INSTALL AND LOAD delta")

        # 3. Configurer l'accès à MinIO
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

        # 4. Identifier le modèle Intermediate
        model_name = TABLE_MAPPING[table_name]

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

        # 5. Lire les résultats Intermediate
        arrow_table = con.execute(
            f"SELECT * FROM {relation}"
        ).to_arrow_table()

        total = arrow_table.num_rows
        print(f"Nombre de lignes à publier : {total}")

        if total == 0:
            raise ValueError(f"La table {model_name} est vide.")

    finally:
        con.close()

    # 6. Configurer Delta Lake pour MinIO
    storage_options = {
        "AWS_ACCESS_KEY_ID": os.environ["MINIO_ROOT_USER"],
        "AWS_SECRET_ACCESS_KEY": os.environ["MINIO_ROOT_PASSWORD"],
        "AWS_ENDPOINT_URL": f"http://{os.environ['MINIO_ENDPOINT']}",
        "AWS_REGION": "us-east-1",
        "AWS_ALLOW_HTTP": "true",
        "AWS_S3_ALLOW_UNSAFE_RENAME": "true",
    }

    # 7. Définir la destination Silver
    destination = (
        f"s3://{BUCKET}/silver/intermediate/{table_name}"
    )

    # 8. Écrire les résultats au format Delta Lake
    write_deltalake(
        destination,
        arrow_table,
        mode="overwrite",
        storage_options=storage_options
    )

    # 9. Vérifier que la table publiée est lisible
    delta = DeltaTable(
        destination,
        storage_options=storage_options
    )

    published_rows = delta.to_pyarrow_table().num_rows

    if published_rows != total:
        raise RuntimeError(
            f"Nombre de lignes incohérent : "
            f"{total} attendues, {published_rows} publiées."
        )

    print(f"Publication réussie : {destination}")
    print(f"Lignes : {published_rows}")
    print(f"Version Delta : {delta.version()}")


if __name__ == "__main__":

    print("🚀 Lancement de la publication Silver pour tous les modèles...")
    
    # On boucle sur toutes les tables définies dans le dictionnaire
    for table_key in TABLE_MAPPING.keys():
        publish(table_key)
        
    print("\n🎉 Toutes les tables ont été publiées avec succès dans MinIO !")
