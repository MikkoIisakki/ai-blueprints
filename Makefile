# Standard Makefile targets — adapt service names and paths for your project
# See .github/agents/devops.md for infrastructure rules

.PHONY: up down logs migrate seed test lint shell-db fresh

## Start all services (build if needed)
up:
	docker compose up --build -d

## Stop and remove containers
down:
	docker compose down

## Follow all service logs
logs:
	docker compose logs -f

## Apply all DB migrations in order
migrate:
	@for f in db/migrations/*.sql; do \
		echo "Applying $$f"; \
		docker compose exec db psql -U $${DB_USER:-app} -d $${DB_NAME:-app} -f "/migrations/$$(basename $$f)"; \
	done

## Apply all seed files in order
seed:
	@for f in db/seeds/*.sql; do \
		echo "Seeding $$f"; \
		docker compose exec db psql -U $${DB_USER:-app} -d $${DB_NAME:-app} -f "/seeds/$$(basename $$f)"; \
	done

## Run tests with coverage (inside container)
test:
	docker compose run --rm api pytest tests/ -q --cov=app --cov-report=term-missing

## Run linter
lint:
	docker compose run --rm api ruff check .

## Open a DB shell
shell-db:
	docker compose exec db psql -U $${DB_USER:-app} -d $${DB_NAME:-app}

## Nuclear reset: down + wipe volumes + up + migrate + seed
fresh: down
	docker compose down -v
	$(MAKE) up
	sleep 3
	$(MAKE) migrate
	$(MAKE) seed
