Great question! First, let me answer your question about persistence, and then I will give you the exact Markdown documentation you can share with your teammates.

### 💾 Will Grafana save my dashboard if I turn off Docker?

**Yes, absolutely.** You set up a Docker volume for Grafana in your `docker-compose.yml`:
```yaml
    volumes:
      - grafana_data:/var/lib/grafana
```
This means Grafana saves everything (dashboards, users, data source configurations) inside a Docker volume called `grafana_data`. Even if you run `docker compose down`, the volume stays intact, and your dashboard will be exactly where you left it when you run `up` again.

*⚠️ **The one exception:** If you ever run `docker compose down -v` (the `-v` deletes volumes), your Grafana dashboards will be lost. So just avoid the `-v` flag!*

---

### 📄 Documentation for Your Team

Here is a complete Markdown guide you can add to your project (e.g., `docs/grafana_setup.md`) so your teammates can replicate exactly what you did.

```markdown
# Grafana Observability Setup Guide

This guide explains how to access the Grafana dashboard and monitor the MinIO Data Lakehouse storage metrics.

## Prerequisites
Ensure your entire Docker stack is running. From the project root, run:
```bash
docker compose -f infra/docker-compose.yml --env-file .env up -d
```
*(Note: If you just pulled the repo for the first time, you may need to use `--build` once).*

## Step 1: Verify Prometheus is Scraping MinIO
Before opening Grafana, ensure Prometheus is successfully talking to MinIO.
1. Go to **`http://localhost:9090/targets`**.
2. Look for the `minio` job. The state must be **`UP`** (green).
   * *If it is DOWN: Check the `docker-compose.yml` to ensure `MINIO_PROMETHEUS_AUTH_TYPE: "public"` is set on the MinIO service.*

## Step 2: Access Grafana
1. Open your browser and go to **`http://localhost:3000`**.
2. Log in with the default credentials:
   * **Username:** `admin`
   * **Password:** `admin`
3. (Optional but recommended) Grafana will prompt you to change the password. You can skip this step for local development.

## Step 3: Add the Prometheus Data Source
If the data source is not already configured:
1. Click on the **Hamburger menu** (top left) -> **Connections** -> **Data Sources**.
2. Click **"Add data source"** and select **Prometheus**.
3. In the **Connection** URL box, type: `http://prometheus:9090` (Do NOT use `localhost`).
4. Scroll down and click **"Save & Test"**. You should see a green message saying "Data source is working".

## Step 4: Import the MinIO Dashboard (From Repository)

Instead of downloading a dashboard from the internet (which may have outdated metric names and cause "No Data" errors), we use the exact JSON file stored in this repository.

1. Click the **"+"** icon in the top right -> **"Import dashboard"**.
2. Click the **"Upload JSON file"** button.
3. Navigate to `infra/grafana/dashboards/minio_dashboard.json` in this repository and select it.
4. On the next screen, select your **Prometheus** data source from the dropdown menu.
5. Click **"Import"**.

The dashboard will now load with all the correct queries for our MinIO version.

## Step 5: Verify the Dashboard
You should now see a populated dashboard showing:
*   **Cluster Capacity:** Usable free bytes.
*   **S3 Requests:** API traffic to MinIO.
*   **Bucket Usage:** Total size of the data lake.


