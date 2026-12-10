"""Pruebas de integración para el ciclo de vida completo de un reporte crítico."""

import io
from pathlib import Path

from app.models import Notification, Report, User
from app.services.cache import cache_service


def _registrar_verificar_y_loguear(
    client, db_session_factory, email: str, full_name: str, password: str
) -> tuple[int, str]:
    """Registra un usuario, lee su código real desde BD, lo verifica y obtiene su JWT."""
    reg = client.post(
        "/api/auth/register",
        json={"email": email, "full_name": full_name, "password": password},
    )
    assert reg.status_code == 201

    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        code = user.verification_code
        user_id = user.id

    assert (
        client.post("/api/auth/verify-email", json={"email": email, "code": code}).status_code
        == 200
    )

    login = client.post(
        "/api/auth/login",
        data={"username": email, "password": password},
    )
    assert login.status_code == 200
    return user_id, login.json()["access_token"]


def test_integracion_ciclo_de_vida_reporte_critico(client, db_session_factory, upload_dir):
    """Valida flujo: imagen -> reporte crítico -> folio -> caché -> Haversine -> resuelto -> alertas."""
    # 1. Preparar actores reales vía API (autor, vecino cercano, vecino lejano y admin)
    autor_id, autor_token = _registrar_verificar_y_loguear(
        client, db_session_factory, "autor.critico@comunisafe.cl", "Autor Crítico", "Password123!"
    )
    cercano_id, cercano_token = _registrar_verificar_y_loguear(
        client, db_session_factory, "vecino.cercano@comunisafe.cl", "Vecino Cercano", "Password123!"
    )
    lejano_id, lejano_token = _registrar_verificar_y_loguear(
        client, db_session_factory, "vecino.lejano@comunisafe.cl", "Vecino Lejano", "Password123!"
    )
    _, admin_token = _registrar_verificar_y_loguear(
        client, db_session_factory, "admin.muni@comunisafe.cl", "Admin Municipal", "AdminPass123!"
    )

    autor_headers = {"Authorization": f"Bearer {autor_token}"}
    cercano_headers = {"Authorization": f"Bearer {cercano_token}"}
    lejano_headers = {"Authorization": f"Bearer {lejano_token}"}
    admin_headers = {"Authorization": f"Bearer {admin_token}"}

    # Configurar ubicación y radio de notificaciones en perfil para vecinos
    assert (
        client.put(
            "/api/users/profile",
            json={
                "latitude": -38.736,
                "longitude": -72.591,
                "notification_radius_km": 5.0,
                "notifications_enabled": True,
            },
            headers=cercano_headers,
        ).status_code
        == 200
    )
    assert (
        client.put(
            "/api/users/profile",
            json={
                "latitude": -33.448,
                "longitude": -70.669,
                "notification_radius_km": 5.0,
                "notifications_enabled": True,
            },
            headers=lejano_headers,
        ).status_code
        == 200
    )

    # 2. Subida de imagen real al sistema de archivos temporal
    imagen_contenido = b"\x89PNG\r\n\x1a\ncontenido-real-de-imagen-prueba"
    upload_resp = client.post(
        "/api/reports/upload-image",
        files={"file": ("evidencia.png", io.BytesIO(imagen_contenido), "image/png")},
    )
    assert upload_resp.status_code == 201
    uploaded_url = upload_resp.json()["url"]
    assert uploaded_url.startswith("/static/uploads/")
    saved_filename = Path(uploaded_url).name
    saved_path = upload_dir / saved_filename
    assert saved_path.exists()
    assert saved_path.read_bytes() == imagen_contenido

    # 3. Sembrar un reporte distante en Santiago y poblar caché georreferenciada en Temuco
    distant_resp = client.post(
        "/api/reports",
        json={
            "title": "Semáforo Santiago",
            "description": "Reporte fuera del radio de Temuco",
            "latitude": -33.448,
            "longitude": -70.669,
            "address": "Alameda 100, Santiago",
            "category": "Seguridad",
            "severity": "medium",
            "image_urls": [],
        },
        headers=lejano_headers,
    )
    assert distant_resp.status_code == 201

    initial_geo_query = client.get(
        "/api/reports",
        params={"lat": -38.735, "lng": -72.590, "radius_km": 3.0, "skip": 0, "limit": 10},
        headers=cercano_headers,
    )
    assert initial_geo_query.status_code == 200
    assert initial_geo_query.json() == []

    geo_cache_key = (
        f"reports:user_{cercano_id}:cat_None:sev_None:q_None:"
        "lat_-38.735:lng_-72.59:r_3.0:skip_0:limit_10"
    )
    assert cache_service.get(geo_cache_key) == []

    # 4. Creación de reporte crítico -> derivación municipal + persistencia de folio + invalidación de caché
    critical_resp = client.post(
        "/api/reports",
        json={
            "title": "Incendio estructural en bodega",
            "description": "Llamas visibles cerca de viviendas",
            "latitude": -38.735,
            "longitude": -72.590,
            "address": "Av. Caupolicán 450, Temuco",
            "category": "Seguridad",
            "severity": "critical",
            "image_urls": [uploaded_url],
        },
        headers=autor_headers,
    )
    assert critical_resp.status_code == 201
    critical_data = critical_resp.json()
    report_id = critical_data["id"]
    ticket = critical_data["municipality_ticket"]

    assert critical_data["status"] == "derivado_muni"
    assert ticket is not None and ticket.startswith("MUNI-TICKET-")
    assert critical_data["image_urls"] == [uploaded_url]

    # Verificar invalidación automática de SimpleCache tras crear el reporte
    assert cache_service.get(geo_cache_key) is None

    # Verificar persistencia real en BD (reporte, folio y alertas iniciales)
    with db_session_factory() as db:
        db_report = db.query(Report).filter(Report.id == report_id).first()
        assert db_report is not None
        assert db_report.status == "derivado_muni"
        assert db_report.municipality_ticket == ticket
        assert db_report.image_urls == [uploaded_url]

        autor_notifs = db.query(Notification).filter(Notification.user_id == autor_id).all()
        cercano_notifs = db.query(Notification).filter(Notification.user_id == cercano_id).all()
        lejano_notifs = db.query(Notification).filter(Notification.user_id == lejano_id).all()
        assert len(autor_notifs) == 1 and autor_notifs[0].type == "municipal_dispatch"
        assert len(cercano_notifs) == 1 and cercano_notifs[0].type == "critical_alert"
        assert len(lejano_notifs) == 0

    # 5. Consulta georreferenciada Haversine por vecino cercano -> repuebla caché y excluye reporte lejano
    repopulated_query = client.get(
        "/api/reports",
        params={"lat": -38.735, "lng": -72.590, "radius_km": 3.0, "skip": 0, "limit": 10},
        headers=cercano_headers,
    )
    assert repopulated_query.status_code == 200
    nearby_reports = repopulated_query.json()
    assert len(nearby_reports) == 1
    assert nearby_reports[0]["id"] == report_id
    assert nearby_reports[0]["municipality_ticket"] == ticket

    # Confirmar repoblación de SimpleCache y lectura consistente desde caché
    cached_value = cache_service.get(geo_cache_key)
    assert cached_value is not None and len(cached_value) == 1
    second_geo_query = client.get(
        "/api/reports",
        params={"lat": -38.735, "lng": -72.590, "radius_km": 3.0, "skip": 0, "limit": 10},
        headers=cercano_headers,
    )
    assert second_geo_query.status_code == 200
    assert second_geo_query.json()[0]["id"] == report_id

    # 6. Cambio de estado a "resuelto" por admin -> invalida caché y genera alertas a vecinos cercanos
    resolve_resp = client.put(
        f"/api/reports/{report_id}/status",
        json={"status": "resuelto"},
        headers=admin_headers,
    )
    assert resolve_resp.status_code == 200
    assert resolve_resp.json()["status"] == "resuelto"
    assert cache_service.get(geo_cache_key) is None

    # Verificar notificaciones de resolución persistidas en BD y visibles vía API
    with db_session_factory() as db:
        db_report_after = db.query(Report).filter(Report.id == report_id).first()
        assert db_report_after.status == "resuelto"

        autor_types = [
            n.type
            for n in db.query(Notification).filter(Notification.user_id == autor_id).all()
        ]
        cercano_types = [
            n.type
            for n in db.query(Notification).filter(Notification.user_id == cercano_id).all()
        ]
        lejano_count = db.query(Notification).filter(Notification.user_id == lejano_id).count()

        assert set(autor_types) == {"municipal_dispatch", "report_status"}
        assert set(cercano_types) == {"critical_alert", "report_resolved"}
        assert lejano_count == 0

    cercano_api_notifs = client.get("/api/notifications", headers=cercano_headers)
    assert cercano_api_notifs.status_code == 200
    assert len(cercano_api_notifs.json()) == 2
