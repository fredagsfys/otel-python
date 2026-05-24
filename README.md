# otel-python

A clean, idiomatic **Python (FastAPI) + OpenTelemetry** template using **zero-code
auto-instrumentation** — traces, metrics, and logs exported over vendor-neutral OTLP
with **no instrumentation code in the application at all**.

OpenTelemetry is enabled by running the app through the `opentelemetry-instrument`
runner:

```bash
opentelemetry-instrument uvicorn app.main:app
```

It configures the SDK and all instrumentations (FastAPI, logging) from the standard
`OTEL_*` environment variables, so you can point it at any OTLP backend (Tempo,
Datadog, Honeycomb, New Relic, …) with **no code changes**, and the app source never
imports OpenTelemetry.

Everything under [`observability/`](observability/) is a local stack used only to
*see* the telemetry while you develop — supporting infrastructure, not part of what
you ship.

## What's inside

| Path | Role |
| --- | --- |
| [`app/main.py`](app/main.py) | Example FastAPI app (`GET /hello`, `GET /health`) — **no OpenTelemetry imports**. |
| [`pyproject.toml`](pyproject.toml) | Deps (incl. `opentelemetry-distro`) + tooling (Ruff, mypy, pytest), managed with `uv`. |
| [`Makefile`](Makefile) | The `server` target runs the app under `opentelemetry-instrument`. |
| [`observability/`](observability/) | Supporting stack to test against: OTel Collector, Tempo, Loki, Prometheus, Grafana. |

> The example is organized by transport because it's a demo. As your service grows
> real domains, slice by domain instead — a package per domain holding its routes,
> logic, and data access — rather than by technical layer.

## Quick start

```bash
make install           # uv sync
make stack             # start collector + Tempo/Loki/Prometheus/Grafana
make server            # run the app under zero-code instrumentation (HTTP :8080)

# generate some telemetry
curl "http://localhost:8080/hello?name=World"
curl "http://localhost:8080/health"
```

`make run` does the stack + server together. (`make` targets wrap `uv` and
`docker compose`; the native commands are `uv run …` and
`opentelemetry-instrument uvicorn app.main:app`.)

### See the telemetry

Open Grafana at <http://localhost:3000> (login `admin` / `admin`) → **Explore**:

- **Traces** — datasource `Tempo`, run TraceQL `{ resource.service.name = "greeter-service-python" }`
- **Metrics** — datasource `Prometheus`, search for `http_server_request_duration_seconds_count` (this _stable_ metric name requires `OTEL_SEMCONV_STABILITY_OPT_IN=http`, which `make server` sets; without it you get the legacy `http_server_duration_milliseconds_count`)
- **Logs** — datasource `Loki`, query `{service_name="greeter-service-python"}`

To watch what the collector receives:

```bash
docker compose -f observability/docker-compose.yaml logs -f otel-collector
```

## How OpenTelemetry is wired

There is **no telemetry code**. `opentelemetry-instrument` loads and starts the SDK
before your app, instruments FastAPI and the `logging` module, and exports all three
signals via OTLP — driven by `OTEL_*` env vars. The app just defines routes and logs
with the standard library:

```python
# app/main.py — note: no OpenTelemetry import
import logging
from fastapi import FastAPI
```

## Running under the OpenTelemetry Operator (Kubernetes)

This template runs the auto-instrumentation manually via `opentelemetry-instrument`.
In Kubernetes, the [OpenTelemetry Operator](https://opentelemetry.io/docs/platforms/kubernetes/operator/)
injects the same mechanism for you — annotate the pod:

```yaml
metadata:
  annotations:
    instrumentation.opentelemetry.io/inject-python: 'true'
```

The operator adds an init container with the instrumentation and sets the
`PYTHONPATH`/`OTEL_*` environment on your container, so you can drop
`opentelemetry-instrument` from the start command and let it manage instrumentation.

## Configuration

Configure through the standard `OTEL_*` environment variables:

| Environment variable | Purpose | Default |
| --- | --- | --- |
| `OTEL_EXPORTER_OTLP_ENDPOINT` | Collector / backend address | `http://localhost:4318` |
| `OTEL_EXPORTER_OTLP_PROTOCOL` | `http/protobuf` (this template) or `grpc` | `grpc` |
| `OTEL_EXPORTER_OTLP_HEADERS` | Auth headers for hosted backends | _(none)_ |
| `OTEL_SERVICE_NAME` | Service name | `greeter-service-python` (set by `make server`) |
| `OTEL_TRACES_SAMPLER` / `_ARG` | Sampling strategy / ratio | `parentbased_always_on` |
| `OTEL_LOGS_EXPORTER` | Logs exporter (`otlp` to export app logs) | `otlp` (set by `make server`) |
| `OTEL_METRIC_EXPORT_INTERVAL` | Metric export interval (ms) | `60000` |
| `OTEL_RESOURCE_ATTRIBUTES` | Extra resource attributes, e.g. `deployment.environment=prod` | _(none)_ |

> The OTLP exporter's protocol defaults to `grpc` (`:4317`). This template uses
> `http/protobuf` (`:4318`) for parity with the bundled collector; `make server`
> sets `OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf` and the plaintext endpoint.

### Switching backends

```bash
# Honeycomb (OTLP/HTTP)
export OTEL_EXPORTER_OTLP_ENDPOINT=https://api.honeycomb.io
export OTEL_EXPORTER_OTLP_HEADERS=x-honeycomb-team=YOUR_KEY
```

## Make targets

```
make install     Install deps (uv sync)
make server      Run under opentelemetry-instrument
make run         Stack + server
make test        Run tests (pytest)
make lint        Ruff check + format check
make format      Ruff format
make typecheck   mypy
make stack       Start the observability stack
make stack-down  Stop the observability stack
```

## License

MIT
