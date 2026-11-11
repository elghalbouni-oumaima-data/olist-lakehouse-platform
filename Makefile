
# ============================================================
# OLIST LAKEHOUSE PLATFORM - DOCKER MANAGEMENT
# ============================================================

.PHONY: help config build rebuild pull up down stop restart \
        status ps logs logs-service \
        shell-jupyter shell-postgres \
        ingest dbt-run dbt-test dbt-build dbt-debug \
        clean reset clean-images prune global-clean

# ------------------------------------------------------------
# CONFIGURATION
# ------------------------------------------------------------

COMPOSE_FILE = infra/docker-compose.yml
ENV_FILE = .env

COMPOSE = docker compose -f $(COMPOSE_FILE) --env-file $(ENV_FILE)

# ------------------------------------------------------------
# HELP
# ------------------------------------------------------------

help:
	@echo ""
	@echo "========== OLIST LAKEHOUSE DOCKER COMMANDS =========="
	@echo ""
	@echo "Infrastructure:"
	@echo "  make config          Validate Docker Compose configuration"
	@echo "  make build           Build Docker images"
	@echo "  make rebuild         Rebuild images without cache"
	@echo "  make pull            Pull latest images"
	@echo "  make up              Start all services"
	@echo "  make down            Stop and remove containers"
	@echo "  make stop            Stop containers"
	@echo "  make restart         Restart services"
	@echo "  make status          Display service status"
	@echo "  make ps              List containers"
	@echo ""
	@echo "Logs:"
	@echo "  make logs            Follow all logs"
	@echo "  make logs-service SERVICE=minio"
	@echo ""
	@echo "Access:"
	@echo "  make shell-jupyter   Open Jupyter shell"
	@echo "  make shell-postgres  Open PostgreSQL shell"
	@echo ""
	@echo "Data Pipeline:"
	@echo "  make ingest          Execute Olist ingestion"
	@echo "  make dbt-run         Execute dbt models"
	@echo "  make dbt-test        Execute dbt tests"
	@echo "  make dbt-build       Execute dbt build"
	@echo "  make dbt-debug       Debug dbt connection"
	@echo ""
	@echo "Cleanup:"
	@echo "  make clean           Delete project containers, volumes and networks"
	@echo "  make clean-images    Also remove project images"
	@echo "  make reset           Clean, rebuild and restart project"
	@echo "  make prune           Remove globally unused Docker resources"
	@echo "  make global-clean    Remove ALL Docker containers, images and volumes"
	@echo "======================================================"
	@echo ""

# ------------------------------------------------------------
# CONFIGURATION VALIDATION
# ------------------------------------------------------------

config:
	$(COMPOSE) config

# ------------------------------------------------------------
# BUILD
# ------------------------------------------------------------

build:
	$(COMPOSE) build

rebuild:
	$(COMPOSE) build --no-cache

pull:
	$(COMPOSE) pull

# ------------------------------------------------------------
# INFRASTRUCTURE LIFECYCLE
# ------------------------------------------------------------

up:
	$(COMPOSE) up -d

down:
	$(COMPOSE) down --remove-orphans

stop:
	$(COMPOSE) stop

restart:
	$(COMPOSE) restart

status:
	$(COMPOSE) ps

ps:
	docker ps -a

# ------------------------------------------------------------
# LOGS
# ------------------------------------------------------------

logs:
	$(COMPOSE) logs -f

logs-service:
	$(COMPOSE) logs -f $(SERVICE)

# ------------------------------------------------------------
# CONTAINER ACCESS
# ------------------------------------------------------------

shell-jupyter:
	$(COMPOSE) exec jupyter bash

shell-postgres:
	$(COMPOSE) exec postgres bash

# ------------------------------------------------------------
# DATA INGESTION
# ------------------------------------------------------------

ingest:
	$(COMPOSE) exec jupyter python /workspace/ingestion/olist_csv.py

# ------------------------------------------------------------
# DBT TRANSFORMATIONS
# ------------------------------------------------------------

dbt-debug:
	cd transform && dbt debug

dbt-run:
	cd transform && dbt run

dbt-test:
	cd transform && dbt test

dbt-build:
	cd transform && dbt build

# ------------------------------------------------------------
# PROJECT CLEANUP
# ------------------------------------------------------------

# Remove project containers, networks and volumes
clean:
	$(COMPOSE) down --volumes --remove-orphans

# Remove project containers, networks, volumes and images
clean-images:
	$(COMPOSE) down --volumes --remove-orphans --rmi all

# Start the project completely from scratch
reset: clean rebuild up

# ------------------------------------------------------------
# GLOBAL DOCKER CLEANUP
# ------------------------------------------------------------

# Remove globally unused Docker resources
prune:
	docker system prune -a --volumes -f

# DANGEROUS: Remove ALL containers, images and volumes
global-clean:
	@echo "WARNING: This will delete Docker resources across ALL projects!"
	@docker ps -aq | xargs -r docker rm -f
	@docker volume ls -q | xargs -r docker volume rm
	@docker image ls -aq | sort -u | xargs -r docker image rm -f
	@docker network ls --filter type=custom -q | xargs -r docker network rm
	@echo "Global Docker cleanup completed."
