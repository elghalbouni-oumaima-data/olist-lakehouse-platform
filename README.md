# olist-lakehouse-platform
Hybrid ELT lakehouse platform: MinIO + Delta Lake, dbt + DuckDB, Airflow, Supabase, Grafana Cloud. Built on the Olist e-commerce dataset.

## 📁 Repository Structure

```text
olist-lakehouse-platform/
├── .github/
│   ├── workflows/            # CI/CD pipelines (GitHub Actions)
│   └── pull_request_template.md
├── docs/
│   ├── architecture/         # Architecture diagram (source + exported PNG)
│   ├── decisions/            # Architecture Decision Records (ADRs)
│   └── data_dictionary.md    # Description of tables and columns
├── infra/
│   ├── docker-compose.yml    # Local stack definition
│   ├── airflow/              # Airflow Dockerfile and dependencies
│   ├── minio/                # Bucket initialization script
│   └── monitoring/           # Prometheus / Alloy configuration
├── ingestion/
│   ├── olist_csv.py          # Olist CSV ingestion
│   ├── open_meteo_api.py     # Weather API ingestion
│   └── common/               # Shared helpers (MinIO client, logging, Delta writer)
├── transform/                # dbt project
│   ├── models/
│   │   ├── staging/          # stg_*  : cleaned, typed, renamed
│   │   ├── intermediate/     # int_*  : joins and business logic
│   │   └── marts/            # dim_* / fct_* : analytics-ready tables
│   ├── tests/                # Custom data quality tests
│   ├── macros/               # Reusable SQL macros
│   └── dbt_project.yml
├── orchestration/
│   └── dags/                 # Airflow DAGs
├── serving/
│   └── sync_to_postgres.py   # Pushes gold marts to Supabase / Neon
├── bi/                       # Power BI file and dashboard screenshots
├── tests/                    # Python unit tests
├── data/                     # Local sample data (git-ignored)
├── .env.example              # Environment variable template
├── Makefile                  # Shortcuts: make up / down / ingest / dbt-run
├── requirements.txt          # Python dependencies
└── README.md
```

## 🧭 What Each Folder Does

| Folder | Purpose |
|---|---|
| `.github/` | GitHub configuration: the PR template and CI/CD workflows (linting, dbt tests, Docker build checks). |
| `docs/` | Project documentation: the architecture diagram, the data dictionary, and ADRs recording *why* each technical choice was made. |
| `infra/` | Everything needed to run the platform locally with Docker Compose: MinIO, Airflow, and the monitoring agent configuration. |
| `ingestion/` | Python scripts that extract data from the sources (Olist CSVs, Open-Meteo API) and load it into the lakehouse. `common/` holds reusable code such as the MinIO client and the Delta Lake writer. |
| `transform/` | The dbt project. It transforms data with DuckDB following the medallion layers and runs data quality tests. |
| `orchestration/` | Airflow DAGs that schedule and coordinate the whole pipeline: Extract → Load → Transform → Test → Serve. |
| `serving/` | Syncs the final gold tables to a cloud PostgreSQL database (Supabase / Neon) for BI access. |
| `bi/` | Power BI report and dashboard screenshots. |
| `tests/` | Unit tests for the Python code (ingestion and serving). |
| `data/` | Local sample data for development. Not tracked by Git. |

## 🏛️ Lakehouse Layers (MinIO)

All data lives in a single S3-compatible MinIO bucket, organized by medallion layer:

```text
s3://lakehouse/
├── landing/   # Raw files exactly as received (CSV / JSON), never modified
├── bronze/    # Raw data loaded as Delta tables, plus ingestion metadata
├── silver/    # Cleaned, typed and joined Delta tables (dbt staging + intermediate)
└── gold/      # Analytics-ready Delta tables (dbt marts), served to BI
```

| Layer | Format | Content | Built by |
|---|---|---|---|
| **Landing** | CSV / JSON | Source files as received | Python ingestion |
| **Bronze** | Delta | Raw data + `_ingested_at`, `_source_file` | Python (delta-rs) |
| **Silver** | Delta | Cleaned, standardized, joined data | dbt + DuckDB |
| **Gold** | Delta | Facts and dimensions for analytics | dbt + DuckDB |

Using Delta Lake on top of object storage provides ACID transactions, schema enforcement and time travel, which is what makes this a **lakehouse** rather than a plain data lake.

## 🏷️ Naming Conventions

| Item | Convention | Example |
|---|---|---|
| Python files / functions | `snake_case` | `load_orders_to_bronze()` |
| dbt staging models | `stg_<source>__<table>` | `stg_olist__orders` |
| dbt intermediate models | `int_<description>` | `int_orders_enriched` |
| dbt marts | `dim_*` / `fct_*` | `fct_orders`, `dim_customers` |
| Airflow DAG ids | `snake_case` | `olist_daily_elt` |
| Environment variables | `UPPER_SNAKE_CASE` | `MINIO_ENDPOINT` |
| Columns | `snake_case`, `_id` for keys, `_at` for timestamps | `order_purchased_at` |

## 🌿 Git Workflow

- `main` is protected: changes go through pull requests with at least one review.
- Feature branches follow `type/short-description` (e.g. `feat/ingest-olist-csv`, `fix/airflow-retry-config`).
- Commits follow [Conventional Commits](https://www.conventionalcommits.org/) (`feat:`, `fix:`, `docs:`, `chore:`).

generate airflow token: python -c "import secrets; print(secrets.token_hex(32))"
