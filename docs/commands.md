
# Olist Lakehouse Platform - Command Reference

This document lists all the essential commands used to build, run, and maintain the Olist Lakehouse Platform.

## 1. Environment Setup & Infrastructure

### Start the entire stack (first time or after Dockerfile changes)
```bash
docker compose -f infra/docker-compose.yml --env-file .env up -d --build
```

### Start the stack (without rebuilding images)
```bash
docker compose -f infra/docker-compose.yml --env-file .env up -d
```

### Stop the stack (keep data)
```bash
docker compose -f infra/docker-compose.yml --env-file .env down
```

### Stop the stack and delete all volumes (WARNING: deletes all data)
```bash
docker compose -f infra/docker-compose.yml --env-file .env down -v
```

### View logs for a specific service
```bash
docker compose -f infra/docker-compose.yml logs -f [service_name]
# Example: docker compose -f infra/docker-compose.yml logs -f minio
```

---

## 2. Ingestion (Bronze Layer)

### Enter the Jupyter container
```bash
docker exec -it olist-lakehouse-jupyter-1 bash
```

### Run the ingestion script (download from Kaggle and store as Delta in MinIO)
```bash
cd /workspace/ingestion
python olist_csv.py
```

*(Note: If the Kaggle download is slow, download the zip manually and place it in `data/`.)*

---

## 3. Transformation (dbt + DuckDB)

### Enter the dbt container
```bash
docker exec -it olist-lakehouse-dbt-1 bash
```

### Navigate to the dbt project
```bash
cd /app/transform
```

### Load seed files (e.g., Brazilian states)
```bash
dbt seed
```

### Run all models and tests
```bash
dbt build
```

### Run only specific layers
```bash
# Staging only
dbt build --select path:models/staging

# Intermediate only
dbt build --select path:models/intermediate

# Marts only
dbt build --select path:models/marts
```

### Run a specific model
```bash
dbt run --select stg_sellers
```

### Test a specific model
```bash
dbt test --select stg_sellers
```

### Preview data from a model
```bash
dbt show --select stg_products --limit 10
```

### Generate and serve dbt documentation (lineage graph)
```bash
dbt docs generate
dbt docs serve --port 8081 --host 0.0.0.0
```
*(Access at `http://localhost:8081`)*

---

## 4. Serving Layer (Silver & Gold Publication)

### Enter the dbt container (scripts are mounted there)
```bash
docker exec -it olist-lakehouse-dbt-1 bash
cd /app/transform/scripts
```

### Publish Staging tables to MinIO Silver
```bash
python publish_staging.py
```

### Publish Intermediate tables to MinIO Silver
```bash
python publish_intermediate.py
```

### Publish Gold tables to Supabase (Cloud PostgreSQL)
```bash
GOLD_TARGET=supabase python publish_gold_postgres.py
```

### Publish Gold tables to a local PostgreSQL (for testing)
```bash
GOLD_TARGET=local python publish_gold_postgres.py
```

---

## 5. Monitoring (Prometheus & Grafana)

### Access Prometheus
- URL: `http://localhost:9090`
- Targets: `http://localhost:9090/targets`
- Query: `http://localhost:9090/graph`

### Access Grafana
- URL: `http://localhost:3000`
- Default credentials: `admin` / `admin`

### Restart Prometheus after config change
```bash
docker compose -f infra/docker-compose.yml --env-file .env restart prometheus
```

### Restart Grafana
```bash
docker compose -f infra/docker-compose.yml --env-file .env restart grafana
```

---

## 6. Git Workflow (Team Collaboration)

### Check current branch
```bash
git branch
```

### Create a new branch (if needed)
```bash
git checkout -b feature/my-feature
```

### Add all changes
```bash
git add .
```

### Commit with a conventional message
```bash
git commit -m "feat(dbt): add staging models for orders"
```

### Push to GitHub (your branch)
```bash
git push origin oumaima-br
```

### Create a Pull Request
- Go to GitHub, select your branch, and click **"Compare & pull request"**.
- Ask your teammate for a review before merging into `main`.

---

## 7. Troubleshooting & Maintenance

### Clean Docker builder cache (if builds fail)
```bash
docker builder prune -af
```

### Remove local Docker images to force rebuild
```bash
docker rmi olist-airflow:local olist-dbt:local olist-jupyter:local olist-minio:local
```

### Check Docker container status
```bash
docker compose -f infra/docker-compose.yml ps
```

### Enter a running container
```bash
docker exec -it [container_name] bash
# Example: docker exec -it olist-lakehouse-minio-1 bash
```

### Check Prometheus logs
```bash
docker compose -f infra/docker-compose.yml logs -f prometheus
```

### Check Grafana logs
```bash
docker compose -f infra/docker-compose.yml logs -f grafana
```

### Check Airflow logs
```bash
docker compose -f infra/docker-compose.yml logs -f airflow-scheduler
```

---

## 8. Useful Shortcuts (Makefile)

If you have the `Makefile` configured, you can use:

```bash
make up       # docker compose up -d --build
make down     # docker compose down
make logs     # docker compose logs -f
make ingest   # run ingestion script
make dbt-run  # cd transform && dbt run && dbt test
```

*(Note: `make` is not available by default on Windows. Use the `run.ps1` PowerShell script instead, or run the raw Docker commands above.)*

---

## 9. Power BI Connection (Local)

### Supabase / PostgreSQL Connection Details (for Power BI):
- **Server:** `aws-1-eu-west-1.pooler.supabase.com`
- **Database:** `postgres`
- **Username:** `postgres.[your-project-ref]`
- **Password:** (your Supabase password)
- **SSL Mode:** `require`

*(If the native PostgreSQL connector fails, use the ODBC driver method as documented in `docs/grafana_setup.md`.)*

docker exec -it olist-lakehouse-airflow-api-server-1 cat /opt/airflow/logs/simple_auth_passwords.json
