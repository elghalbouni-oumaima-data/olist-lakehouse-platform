
from datetime import datetime, timedelta

from airflow import DAG
from airflow.providers.standard.operators.bash import BashOperator
import os

# Récupère le chemin (avec une valeur par défaut si la variable n'existe pas)
DBT_PATH = os.getenv("DBT_EXECUTABLE_PATH", "/home/airflow/.local/bin/dbt")

with DAG(
    dag_id="olist_lakehouse_pipeline",
    description="Pipeline Olist : Kaggle vers Supabase PostgreSQL Cloud",
    start_date=datetime(2026, 11, 1),
    schedule=None,
    catchup=False,
    max_active_runs=1,
    default_args={
        "retries": 1,
        "retry_delay": timedelta(minutes=2),
    },
    tags=["olist", "dataops", "lakehouse", "supabase"],
) as dag:

    # 1. Kaggle -> MinIO Landing et Raw
    ingestion = BashOperator(
        task_id="ingestion_olist",
        bash_command=(
            "python /opt/project/ingestion/olist_csv.py"
        ),
    )

    # 2. Landing CSV -> Bronze Delta Lake
    bronze = BashOperator(
        task_id="create_bronze",
        bash_command=(
            "python /opt/project/ingestion/bronze/csv_to_delta.py --all"
        ),
    )

    # 3. Transformations dbt -> DuckDB Gold
    transformations = BashOperator(
        task_id="dbt_transformations",
        bash_command=(
            "cd /opt/project/transform && "
            f"{DBT_PATH} run "
            "--select +marts --profiles-dir . "
            "--log-path /tmp/dbt_airflow_logs "
            "--target-path /tmp/dbt_airflow_target"
        ),
    )

    # 4. Tests de qualité dbt
    tests = BashOperator(
        task_id="dbt_tests",
        bash_command=(
            "cd /opt/project/transform && "
            f"{DBT_PATH} test "
            "--select +marts --profiles-dir . "
            "--log-path /tmp/dbt_airflow_logs "
            "--target-path /tmp/dbt_airflow_target"
        ),
    )

    # 5. DuckDB Gold -> Supabase PostgreSQL Cloud
    publication = BashOperator(
        task_id="publish_gold_supabase",
        bash_command=(
            "GOLD_TARGET=supabase "
            "python /opt/project/serving/scripts/"
            "publish_gold_postgres.py"
        ),
    )

    # Ordre d'exécution
    ingestion >> bronze >> transformations >> tests >> publication
