COMPOSE := docker compose -f observability/docker-compose.yaml

# Dev-only OTEL_* settings. opentelemetry-instrument reads these to configure the
# exporters and instrumentations. Stable HTTP semantic conventions, OTLP logs on,
# and a faster 5s metric interval for local feedback. Log export is handled by the
# opentelemetry-instrumentation-logging package (auto-loaded), so no separate
# logging-enable flag is needed — OTEL_LOGS_EXPORTER=otlp is enough.
OTEL_DEV_ENV := OTEL_SERVICE_NAME=greeter-service-python \
                OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf \
                OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4318 \
                OTEL_LOGS_EXPORTER=otlp \
                OTEL_SEMCONV_STABILITY_OPT_IN=http \
                OTEL_METRIC_EXPORT_INTERVAL=5000

.PHONY: help install run server stack stack-down test lint format typecheck clean

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

install: ## Install dependencies into the uv-managed virtualenv
	uv sync

run: stack server ## Start the observability stack and run the app

server: ## Run the app under zero-code auto-instrumentation (expects the stack to be up)
	$(OTEL_DEV_ENV) uv run opentelemetry-instrument uvicorn app.main:app --host 0.0.0.0 --port 8080

stack: ## Start the supporting observability stack (collector, Tempo, Loki, Prometheus, Grafana)
	$(COMPOSE) up -d

stack-down: ## Stop the observability stack
	$(COMPOSE) down

test: ## Run tests
	uv run pytest

lint: ## Lint with Ruff
	uv run ruff check .
	uv run ruff format --check .

format: ## Format with Ruff
	uv run ruff format .

typecheck: ## Type-check with mypy
	uv run mypy app

clean: ## Remove caches
	rm -rf .pytest_cache .mypy_cache .ruff_cache
