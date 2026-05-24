# Quick Reference

## Run

```bash
make install                        # uv sync
make stack                          # collector + Tempo + Loki + Prometheus + Grafana
make server                         # run under opentelemetry-instrument (HTTP :8080)
```

## Test

```bash
curl "http://localhost:8080/hello?name=World"
curl "http://localhost:8080/health"
open http://localhost:3000          # Grafana (admin/admin) → Explore
```

## The whole "setup": a runner, no code

```bash
opentelemetry-instrument uvicorn app.main:app --host 0.0.0.0 --port 8080
```

That's it — the runner starts the SDK and instruments FastAPI and `logging` from
`OTEL_*` env vars. The application imports no OpenTelemetry.

> Run bare like this, the SDK uses its defaults (OTLP/gRPC on `:4317`, traces +
> metrics, no log export). To match the bundled collector you also need the
> `OTEL_*` env below — `make server` sets them for you (`OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf`,
> `OTEL_LOGS_EXPORTER=otlp`, `OTEL_SEMCONV_STABILITY_OPT_IN=http`, …).

## Application logging

Use the standard library; auto-instrumentation correlates logs with the active span
and exports them via OTLP (with `OTEL_LOGS_EXPORTER=otlp`):

```python
import logging
logging.getLogger("greeter").info("served request route=%s", "/hello")
```

## Optional: custom spans

You don't need OpenTelemetry for FastAPI tracing. For your own logic:

```python
from opentelemetry import trace

tracer = trace.get_tracer("my-service")
with tracer.start_as_current_span("do_work") as span:
    span.set_attribute("user.id", "123")
    ...
```

## Environment variables

```bash
OTEL_EXPORTER_OTLP_ENDPOINT=http://localhost:4318   # collector / backend
OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf           # or grpc (default)
OTEL_EXPORTER_OTLP_HEADERS=api-key=YOUR_KEY         # hosted backend auth
OTEL_SERVICE_NAME=greeter-service-python
OTEL_LOGS_EXPORTER=otlp                             # export app logs
OTEL_TRACES_SAMPLER=parentbased_traceidratio
OTEL_TRACES_SAMPLER_ARG=0.1                          # sample 10% of traces
OTEL_METRIC_EXPORT_INTERVAL=5000                     # faster local feedback (ms)
```

## Commands

```
make install / server / run
make test / lint / format / typecheck
make stack / stack-down
```
