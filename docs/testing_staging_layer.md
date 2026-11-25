
### 📄 File: `docs/testing_staging_layer.md`

# Testing the Staging Layer (dbt + DuckDB)

This document outlines the standard operating procedure (SOP) for testing and validating the dbt staging layer in our local Lakehouse environment. 

## Prerequisites
Ensure your Docker containers are running:
```bash
make up
```

## Step 1: Access the dbt Container
Because dbt is running inside a Docker container with DuckDB, you must execute the commands from inside the environment.
```bash
docker exec -it olist-lakehouse-dbt-1 bash
cd /app/transform


## Step 2: Load the Seed Data
*Crucial Step:* Because DuckDB is running in `:memory:`, we must load the static reference CSV (e.g., Brazilian states) into the database before running our models.
```bash
dbt seed
```

## Step 3: Build and Test the Models
To run the SQL transformations and execute the data quality tests simultaneously, use the `dbt build` command. 

To test **only** the staging folder:
```bash
dbt build --select path:models/staging
```

To test a **specific** model:
```bash
dbt build --select stg_sellers
```
*Note: `dbt build` will automatically handle the dependency graph (e.g., building the seed before the model that joins to it) and run the tests defined in `schema.yml`.*

## Step 4: Manual Data Inspection
To manually verify that the data cleaning (like casting, COALESCE, and JOINs) worked correctly, use `dbt show`:
```bash
dbt show --select stg_sellers --limit 10
```
**What to check:**
- Are state codes (e.g., `SP`) successfully mapped to full names (e.g., `São Paulo`)?
- Are zip codes preserving leading zeros (e.g., `01001` instead of `1001`)?
- Are timestamps retaining the time component (e.g., `14:30:00`)?

## Step 5: Generate and View Documentation
To verify the lineage graph and read the descriptions written in `schema.yml`:
```bash
dbt docs generate
dbt docs serve --port 8081 --host 0.0.0.0
```
Open `http://localhost:8081` in your browser. Click the blue graph icon in the bottom right to view the DAG.
```

---

### 💾 The Commit Message

Once you save this file, here is the commit message to use:

```text
docs(dbt): add markdown guide for testing the staging layer

- Created `docs/testing_staging_layer.md`
- Documented commands for container access, seed loading, and `dbt build`
- Added instructions for manual inspection using `dbt show`
- Outlined the process for generating and viewing dbt documentation
```

*(Pro tip: Before committing, make sure to run `git add docs/testing_staging_layer.md` and `git add transform/` to catch any uncommitted SQL or YAML files you updated during this phase).*