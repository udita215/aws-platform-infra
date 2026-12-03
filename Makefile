# Load Floci settings from .env for every command run through make.
# The variables apply only inside make, never to your terminal.
-include .env
export

COMPOSE := docker compose -f local/compose.yaml

.PHONY: help up down logs whoami check-env

help: ## List available commands
	@grep -E '^[a-zA-Z_-]+:.*## ' Makefile | awk -F ':.*## ' '{printf "  %-12s %s\n", $$1, $$2}'

check-env: ## Stop if .env is missing or not pointing at Floci
	@test -f .env || (echo "Missing .env" && exit 1)
	@test -n "$(AWS_ENDPOINT_URL)" || (echo "AWS_ENDPOINT_URL not set in .env" && exit 1)
	@echo "Using endpoint: $(AWS_ENDPOINT_URL)"

up: ## Start Floci
	$(COMPOSE) up -d

down: ## Stop Floci
	$(COMPOSE) down

logs: ## Follow Floci logs
	$(COMPOSE) logs -f

whoami: check-env ## Confirm the AWS CLI is talking to Floci
	aws sts get-caller-identity
