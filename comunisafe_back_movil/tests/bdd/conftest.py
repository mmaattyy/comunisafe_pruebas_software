"""Configuración y pasos compartidos para las pruebas BDD con SQLite en memoria aislado."""

import sys
from pathlib import Path

# Asegurar que la raíz del proyecto esté en sys.path al ejecutar `pytest tests/bdd`
PROJECT_ROOT = str(Path(__file__).resolve().parents[2])
if PROJECT_ROOT not in sys.path:
    sys.path.insert(0, PROJECT_ROOT)

import httpx
import pytest
from fastapi.testclient import TestClient
from pytest_bdd import given, parsers, then
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker
from sqlalchemy.pool import StaticPool

from app.auth import get_password_hash
from app.database import Base, get_db
from app.models import Notification, User
from app.services.cache import cache_service
from main import app


@pytest.fixture(autouse=True, scope="function")
def bdd_isolated_db(monkeypatch):
    """Crea una base de datos SQLite en memoria aislada por cada escenario BDD."""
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

    # Evitar llamadas de red reales a SMTP y al cliente municipal externo
    async def mock_municipality_post(*args, **kwargs):
        raise httpx.ConnectError("Simulación municipal aislada sin red")

    monkeypatch.setattr(
        "app.services.municipality_client.httpx.AsyncClient.post",
        mock_municipality_post,
    )
    monkeypatch.setattr("app.routers.auth.send_verification_email", lambda email, code: None)
    monkeypatch.setattr("app.routers.auth.send_password_reset_email", lambda email, code: None)

    yield {"engine": engine, "session_factory": TestingSessionLocal}

    cache_service.invalidate_all()
    app.dependency_overrides.clear()
    app.dependency_overrides.update(previous_overrides)
    Base.metadata.drop_all(bind=engine)
    engine.dispose()


@pytest.fixture
def client(bdd_isolated_db):
    """Retorna un cliente de pruebas FastAPI conectado a la BD aislada del escenario."""
    return TestClient(app)


@pytest.fixture
def db_session_factory(bdd_isolated_db):
    """Retorna la fábrica de sesiones SQLAlchemy de la BD aislada."""
    return bdd_isolated_db["session_factory"]


@pytest.fixture
def context():
    """Almacena el estado compartido entre pasos Given/When/Then de un escenario."""
    return {
        "response": None,
        "tokens": {},
        "reports": {},
        "last_token": None,
    }


def _create_user_in_db(
    db_session_factory,
    email: str,
    full_name: str,
    password: str,
    is_verified: bool = True,
    latitude: float = -38.737,
    longitude: float = -72.591,
    notifications_enabled: bool = True,
    notification_radius_km: float = 5.0,
) -> User:
    """Crea o retorna un usuario en la BD aislada respetando la regla de rol por prefijo."""
    role = "admin" if email.startswith("admin") else "citizen"
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        if not user:
            user = User(
                email=email,
                password_hash=get_password_hash(password),
                full_name=full_name,
                role=role,
                is_verified=is_verified,
                verification_code=None if is_verified else "654321",
                latitude=latitude,
                longitude=longitude,
                notifications_enabled=notifications_enabled,
                notification_radius_km=notification_radius_km,
            )
            db.add(user)
            db.commit()
            db.refresh(user)
        return user


def _login_user(client: TestClient, context: dict, email: str, password: str) -> str:
    """Autentica al usuario vía endpoint /api/auth/login y guarda su token en el contexto."""
    response = client.post(
        "/api/auth/login",
        data={"username": email, "password": password},
    )
    assert response.status_code == 200, f"Error al autenticar {email}: {response.text}"
    token = response.json()["access_token"]
    context["tokens"][email] = token
    context["last_token"] = token
    return token


# ----------------- PASOS COMPARTIDOS (GIVEN) -----------------


@given(
    parsers.parse(
        'que existe un usuario registrado con correo "{email}", nombre "{full_name}" y contraseña "{password}"'
    )
)
def step_given_registered_user(db_session_factory, email, full_name, password):
    _create_user_in_db(db_session_factory, email, full_name, password, is_verified=False)


@given(
    parsers.parse(
        'que existe un usuario registrado no verificado con correo "{email}", nombre "{full_name}" y contraseña "{password}"'
    )
)
def step_given_unverified_user(db_session_factory, email, full_name, password):
    _create_user_in_db(db_session_factory, email, full_name, password, is_verified=False)


@given(
    parsers.parse(
        'que existe un usuario verificado con correo "{email}", nombre "{full_name}" y contraseña "{password}"'
    )
)
def step_given_verified_user(db_session_factory, email, full_name, password):
    _create_user_in_db(db_session_factory, email, full_name, password, is_verified=True)


@given(
    parsers.parse(
        'que existe un usuario verificado y autenticado como "{email}" con contraseña "{password}"'
    )
)
def step_given_authenticated_user(client, db_session_factory, context, email, password):
    _create_user_in_db(db_session_factory, email, email.split("@")[0], password, is_verified=True)
    _login_user(client, context, email, password)


@given(
    parsers.parse(
        'existe un usuario verificado y autenticado como "{email}" con contraseña "{password}"'
    )
)
def step_and_authenticated_user(client, db_session_factory, context, email, password):
    _create_user_in_db(db_session_factory, email, email.split("@")[0], password, is_verified=True)
    _login_user(client, context, email, password)


@given(
    parsers.parse(
        'existe un vecino verificado "{email}" ubicado en latitud {lat:f} y longitud {lng:f} con radio de notificación {radius:f} km y alertas activadas'
    )
)
def step_given_nearby_neighbor_enabled(db_session_factory, email, lat, lng, radius):
    _create_user_in_db(
        db_session_factory,
        email=email,
        full_name="Vecino Cercano",
        password="Password123!",
        is_verified=True,
        latitude=lat,
        longitude=lng,
        notifications_enabled=True,
        notification_radius_km=radius,
    )


@given(
    parsers.parse(
        'existe un vecino verificado "{email}" ubicado en latitud {lat:f} y longitud {lng:f} con radio de notificación {radius:f} km y alertas desactivadas'
    )
)
def step_given_nearby_neighbor_disabled(db_session_factory, email, lat, lng, radius):
    _create_user_in_db(
        db_session_factory,
        email=email,
        full_name="Vecino Silenciado",
        password="Password123!",
        is_verified=True,
        latitude=lat,
        longitude=lng,
        notifications_enabled=False,
        notification_radius_km=radius,
    )


@given(
    parsers.parse(
        'que existe un vecino verificado "{email}" ubicado en latitud {lat:f} y longitud {lng:f} con radio de notificación {radius:f} km y alertas activadas'
    )
)
def step_given_neighbor_enabled_standalone(db_session_factory, email, lat, lng, radius):
    _create_user_in_db(
        db_session_factory,
        email=email,
        full_name="Vecino Alerta",
        password="Password123!",
        is_verified=True,
        latitude=lat,
        longitude=lng,
        notifications_enabled=True,
        notification_radius_km=radius,
    )


# ----------------- PASOS COMPARTIDOS (THEN) -----------------


@then(parsers.parse("la respuesta tiene código de estado {status_code:d}"))
def step_then_status_code(context, status_code):
    assert context["response"] is not None
    assert context["response"].status_code == status_code, (
        f"Se esperaba {status_code}, se obtuvo {context['response'].status_code}: "
        f"{context['response'].text}"
    )


@then(parsers.parse('el detalle de error es "{detail}"'))
def step_then_error_detail_exact(context, detail):
    body = context["response"].json()
    assert body.get("detail") == detail


@then(parsers.parse('el detalle de error contiene "{fragment}"'))
def step_then_error_detail_contains(context, fragment):
    body = context["response"].json()
    assert fragment in body.get("detail", "")


@then(parsers.parse('el mensaje de respuesta es "{message}"'))
def step_then_message_exact(context, message):
    body = context["response"].json()
    assert body.get("message") == message


@then(parsers.parse('el mensaje de respuesta contiene "{fragment}"'))
def step_then_message_contains(context, fragment):
    body = context["response"].json()
    assert fragment in body.get("message", "")


@then(parsers.parse('el reporte retornado tiene estado "{status}"'))
def step_then_report_status(context, status):
    body = context["response"].json()
    assert body["status"] == status


@then(parsers.parse('el reporte retornado tiene estado "{status}" y sin folio municipal'))
def step_then_report_status_without_ticket(context, status):
    body = context["response"].json()
    assert body["status"] == status
    assert body["municipality_ticket"] is None


@then(
    parsers.parse(
        'el reporte retornado tiene estado "{status}" y un folio municipal con prefijo "{prefix}"'
    )
)
def step_then_report_status_with_ticket(context, status, prefix):
    body = context["response"].json()
    assert body["status"] == status
    assert body["municipality_ticket"] is not None
    assert body["municipality_ticket"].startswith(prefix)


@then(
    parsers.parse(
        'el usuario "{email}" recibe una notificación de tipo "{notif_type}" con título "{title}"'
    )
)
def step_then_user_receives_notification(db_session_factory, email, notif_type, title):
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        assert user is not None
        notifications = db.query(Notification).filter(Notification.user_id == user.id).all()
        assert any(
            n.type == notif_type and n.title == title for n in notifications
        ), f"Notificaciones encontradas para {email}: {[(n.type, n.title) for n in notifications]}"


@then(parsers.parse('el usuario "{email}" tiene {count:d} notificaciones registradas'))
def step_then_user_notification_count(db_session_factory, email, count):
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        assert user is not None
        total = db.query(Notification).filter(Notification.user_id == user.id).count()
        assert total == count
