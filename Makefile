.PHONY: up down logs ingest dbt-run

up:
	docker compose -f infra/docker-compose.yml --env-file .env up -d

down:
	docker compose -f infra/docker-compose.yml down

logs:
	docker compose -f infra/docker-compose.yml logs -f

ingest:
	python ingestion/olist_csv.py

dbt-run:
	cd transform && dbt run && dbt test
