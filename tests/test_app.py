from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_hello_default() -> None:
    res = client.get("/hello")
    assert res.status_code == 200
    assert res.json() == {"message": "Hello, World!"}


def test_hello_named() -> None:
    res = client.get("/hello", params={"name": "Ada"})
    assert res.status_code == 200
    assert res.json() == {"message": "Hello, Ada!"}


def test_health() -> None:
    res = client.get("/health")
    assert res.status_code == 200
    assert res.json() == {"status": "ok"}
