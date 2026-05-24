"""Example FastAPI service.

There is no OpenTelemetry code here. Telemetry is enabled at runtime by the
zero-code runner: ``opentelemetry-instrument uvicorn app.main:app``. It instruments
FastAPI (server spans + ``http.server.*`` metrics) and the standard ``logging``
module (logs are correlated with the active span and exported), all configured via
standard ``OTEL_*`` environment variables.
"""

import logging

from fastapi import FastAPI

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger("greeter")

app = FastAPI()


@app.get("/hello")
def hello(name: str = "World") -> dict[str, str]:
    logger.info("served greeting name=%s", name)
    return {"message": f"Hello, {name}!"}


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
