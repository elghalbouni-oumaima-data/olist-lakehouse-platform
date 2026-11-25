
import os
import duckdb
from sqlalchemy import create_engine, text
from sqlalchemy.engine import URL

# ==========================================
# 1. Tables Gold à publier
# ==========================================

TABLES = [
    "fct_orders",
    "fct_order_items",
    "fct_order_payments",
    "fact_order_reviews",
    "dim_customers",
    "dim_payment_type",
    "dim_date",
    "dim_products",
    "dim_sellers",
]

# ==========================================
# 2. Choisir la destination PostgreSQL
# ==========================================

TARGET = os.getenv("GOLD_TARGET", "local").lower()

if TARGET == "supabase":
    prefix = "SUPABASE_DB"
elif TARGET == "local":
    prefix = "BI_DB"
else:
    raise ValueError(
        f"Destination inconnue : {TARGET}"
    )

print(f"Destination : {TARGET}")

# ==========================================
# 3. Connexion PostgreSQL
# ==========================================

url = URL.create(
    drivername="postgresql+psycopg2",
    username=os.environ[f"{prefix}_USER"],
    password=os.environ[f"{prefix}_PASSWORD"],
    host=os.environ[f"{prefix}_HOST"],
    port=int(os.environ[f"{prefix}_PORT"]),
    database=os.environ[f"{prefix}_NAME"],
)

connect_args = {}

if TARGET == "supabase":
    connect_args["sslmode"] = os.getenv(
        "SUPABASE_DB_SSLMODE", "require"
    )

engine = create_engine(
    url,
    connect_args=connect_args,
    pool_pre_ping=True,
)

# ==========================================
# 4. Connexion DuckDB (lecture seule)
# ==========================================

con = duckdb.connect(
    os.environ["DUCKDB_PATH"],
    read_only=True
)

try:

    # ======================================
    # 5. Créer le schéma Gold
    # ======================================

    with engine.begin() as conn:
        conn.execute(
            text("CREATE SCHEMA IF NOT EXISTS gold")
        )

    print("Schéma gold prêt.")

    # ======================================
    # 6. Publier les 9 tables Gold
    # ======================================

    for table in TABLES:

        print(f"\nPublication : {table}")

        # Lire les données Gold dans DuckDB
        df = con.execute(
            f'SELECT * FROM main_marts."{table}"'
        ).fetchdf()

        source_count = len(df)

        # Transférer vers PostgreSQL
        with engine.begin() as conn:

            df.to_sql(
                name=table,
                con=conn,
                schema="gold",
                if_exists="replace",
                index=False,
                chunksize=5000,
                method="multi",
            )

            # Vérifier le nombre de lignes
            destination_count = conn.execute(
                text(
                    f'SELECT COUNT(*) FROM gold."{table}"'
                )
            ).scalar_one()

            if source_count != destination_count:
                raise RuntimeError(
                    f"Erreur de comptage : {table}. "
                    f"Source={source_count}, "
                    f"Destination={destination_count}"
                )

        print(
            f"OK : {source_count} lignes transférées"
        )

    print(
        f"\nPublication Gold terminée vers {TARGET} !"
    )

finally:
    con.close()
    engine.dispose()
