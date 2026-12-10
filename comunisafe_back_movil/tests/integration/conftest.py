"""Configuración de entorno para pruebas de integración reales entre componentes."""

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

from app.config import settings
from app.database import Base, get_db
from app.services.cache import cache_service
from main import app


@pytest.fixture(autouse=True, scope="function")
def integration_env(tmp_path, monkeypatch):
    """Configura BD SQLite real en archivo temporal, carpeta de uploads y red aislada."""
    db_file = tmp_path / "integration_test.db"
    upload_dir = tmp_path / "uploads"
    upload_dir.mkdir(parents=True, exist_ok=True)

    engine = create_engine(
        f"sqlite:///{db_file}",
        connect_args={"check_same_thread": False},
    )
    IntegrationSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=engine)
    Base.metadata.create_all(bind=engine)

    def override_get_db():
        db = IntegrationSessionLocal()
        try:
            yield db
        finally:
            db.close()

    previous_overrides = app.dependency_overrides.copy()
    app.dependency_overrides[get_db] = override_get_db
    cache_service.invalidate_all()

    # Usar carpeta temporal real para escritura de imágenes subidas
    monkeypatch.setattr("app.routers.reports.UPLOAD_DIR", str(upload_dir))

    # Asegurar que no se realicen envíos SMTP reales ni peticiones HTTP externas
    monkeypatch.setattr(settings, "SMTP_USER", "")
    monkeypatch.setattr(settings, "SMTP_PASSWORD", "")

    async def mock_external_http_post(*args, **kwargs):
        return httpx.Response(
            status_code=201,
            json={"accepted": True},
            request=httpx.Request("POST", settings.MUNICIPALITY_API_URL),
        )

    monkeypatch.setattr(
        "app.services.municipality_client.httpx.AsyncClient.post",
        mock_external_http_post,
    )

    yield {
        "engine": engine,
        "session_factory": IntegrationSessionLocal,
        "upload_dir": upload_dir,
        "db_file": db_file,
    }

    cache_service.invalidate_all()
    app.dependency_overrides.clear()
    app.dependency_overrides.update(previous_overrides)
    Base.metadata.drop_all(bind=engine)
    engine.dispose()


@pytest.fixture
def client(integration_env):
    """Retorna TestClient de FastAPI conectado a la BD temporal de integración."""
    return TestClient(app)


@pytest.fixture
def db_session_factory(integration_env):
    """Retorna la fábrica de sesiones SQLAlchemy de la BD temporal."""
    return integration_env["session_factory"]


@pytest.fixture
def upload_dir(integration_env):
    """Retorna la ruta temporal donde se almacenan las imágenes subidas."""
    return integration_env["upload_dir"]
