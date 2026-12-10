"""Configuración y fixtures compartidos para las pruebas unitarias."""

import sys
from pathlib import Path

# Asegurar que la raíz del proyecto esté en sys.path al ejecutar pytest directamente
PROJECT_ROOT = str(Path(__file__).resolve().parents[2])
if PROJECT_ROOT not in sys.path:
    sys.path.insert(0, PROJECT_ROOT)

import httpx
import pytest
from fastapi.testclient import TestClient
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.database import Base, get_db
from app.services.cache import cache_service
from main import app


@pytest.fixture(autouse=True, scope="function")
def unit_isolated_db(monkeypatch):
    """Proporciona una base de datos SQLite en memoria aislada para cada prueba unitaria."""
    engine = create_engine(
        "sqlite:///:memory:",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )
    TestingSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    Base.metadata.create_all(bind=engine)

    def override_get_db():
        db = TestingSessionLocal()
        try:
            yield db
        finally:
            db.close()

    previous_overrides = app.dependency_overrides.copy()
    app.dependency_overrides[get_db] = override_get_db
    cache_service.invalidate_all()

    async def mock_municipality_post(*args, **kwargs):
        raise httpx.ConnectError("Simulación municipal aislada en pruebas unitarias")

    monkeypatch.setattr(
        "app.services.municipality_client.httpx.AsyncClient.post",
        mock_municipality_post,
    )
    monkeypatch.setattr("app.routers.auth.send_verification_email", lambda email, code: None)
    monkeypatch.setattr("app.routers.auth.send_password_reset_email", lambda email, code: None)

    yield TestingSessionLocal

    cache_service.invalidate_all()
    app.dependency_overrides.clear()
    app.dependency_overrides.update(previous_overrides)
    Base.metadata.drop_all(bind=engine)
    engine.dispose()


@pytest.fixture
def db_session(unit_isolated_db):
    """Entrega una sesión de base de datos en memoria para aserciones directas."""
    db = unit_isolated_db()
    try:
        yield db
    finally:
        db.close()


@pytest.fixture
def client(unit_isolated_db):
    """Entrega un TestClient de FastAPI conectado a la BD aislada."""
    return TestClient(app)
