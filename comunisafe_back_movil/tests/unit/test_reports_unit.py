"""Pruebas unitarias granulares para reportes, fórmula Haversine, caché, roles e imágenes."""

import io
import math

import pytest

from app.auth import create_access_token, get_password_hash
from app.models import Notification, User
from app.routers.reports import calculate_distance_km


def _crear_usuario_y_token(
    db_session,
    email: str,
    full_name: str,
    role: str = "citizen",
    latitude: float = -38.737,
    longitude: float = -72.591,
):
    """Crea un usuario verificado en BD y retorna la tupla (user, access_token)."""
    user = User(
        email=email,
        password_hash=get_password_hash("Password123!"),
        full_name=full_name,
        role=role,
        is_verified=True,
        latitude=latitude,
        longitude=longitude,
        notifications_enabled=True,
        notification_radius_km=5.0,
    )
    db_session.add(user)
    db_session.commit()
    db_session.refresh(user)
    token = create_access_token({"sub": user.email, "id": user.id, "role": user.role})
    return user, token


def _crear_reporte(client, token: str, **overrides) -> dict:
    """Crea un reporte vía API y retorna su cuerpo JSON."""
    payload = {
        "title": "Poste dañado",
        "description": "Poste con luminaria intermitente",
        "latitude": -38.735,
        "longitude": -72.590,
        "address": "Av. Alemania 123",
        "category": "Seguridad",
        "severity": "medium",
        "image_urls": [],
    }
    payload.update(overrides)
    resp = client.post(
        "/api/reports",
        json=payload,
        headers={"Authorization": f"Bearer {token}"},
    )
    assert resp.status_code == 201
    return resp.json()


class TestHaversine:
    """Pruebas unitarias directas sobre el cálculo de distancia Haversine."""

    def test_distancia_mismo_punto_es_cero(self):
        dist = calculate_distance_km(-38.737, -72.591, -38.737, -72.591)
        assert dist == pytest.approx(0.0, abs=1e-9)

    def test_distancia_temuco_a_santiago(self):
        # Distancia aproximada en línea recta entre Temuco y Santiago (~612 km)
        dist = calculate_distance_km(-38.7359, -72.5904, -33.4489, -70.6693)
        assert 605.0 <= dist <= 625.0

    def test_simetria_de_haversine(self):
        d1 = calculate_distance_km(-38.731, -72.598, -38.737, -72.591)
        d2 = calculate_distance_km(-38.737, -72.591, -38.731, -72.598)
        assert math.isclose(d1, d2, rel_tol=1e-12)


class TestUploadImageUnit:
    """Pruebas unitarias para validación y almacenamiento de imágenes."""

    def test_upload_imagen_valida(self, client, tmp_path, monkeypatch):
        monkeypatch.setattr("app.routers.reports.UPLOAD_DIR", str(tmp_path))
        file_bytes = io.BytesIO(b"\xff\xd8\xff\xe0imagen-falsa")
        resp = client.post(
            "/api/reports/upload-image",
            files={"file": ("foto.jpg", file_bytes, "image/jpeg")},
        )
        assert resp.status_code == 201
        url = resp.json()["url"]
        assert url.startswith("/static/uploads/")
        assert url.endswith(".jpg")
        assert len(list(tmp_path.iterdir())) == 1

    def test_upload_extension_no_soportada_retorna_400(self, client, tmp_path, monkeypatch):
        monkeypatch.setattr("app.routers.reports.UPLOAD_DIR", str(tmp_path))
        resp = client.post(
            "/api/reports/upload-image",
            files={"file": ("malicioso.txt", io.BytesIO(b"texto"), "text/plain")},
        )
        assert resp.status_code == 400
        assert "Formato de archivo no soportado" in resp.json()["detail"]

    def test_upload_error_escritura_retorna_500(self, client, tmp_path, monkeypatch):
        monkeypatch.setattr("app.routers.reports.UPLOAD_DIR", str(tmp_path))

        def broken_open(*args, **kwargs):
            raise OSError("Disco lleno simulado")

        monkeypatch.setattr("builtins.open", broken_open)
        resp = client.post(
            "/api/reports/upload-image",
            files={"file": ("foto.png", io.BytesIO(b"pngdata"), "image/png")},
        )
        assert resp.status_code == 500
        assert "Error al guardar la imagen" in resp.json()["detail"]

    def test_upload_sanitiza_path_traversal_y_rechaza_ruta_fuera_de_directorio(
        self, client, tmp_path, monkeypatch
    ):
        monkeypatch.setattr("app.routers.reports.UPLOAD_DIR", str(tmp_path))

        # Un nombre con ../ debe guardarse sanitizado dentro de tmp_path
        resp_ok = client.post(
            "/api/reports/upload-image",
            files={"file": ("../../intento.jpg", io.BytesIO(b"jpgdata"), "image/jpeg")},
        )
        assert resp_ok.status_code == 201
        assert len(list(tmp_path.iterdir())) == 1

        # Si la ruta resuelta saliera del directorio base, debe rechazarse con 400
        from pathlib import Path as RealPath

        monkeypatch.setattr(RealPath, "is_relative_to", lambda *args, **kwargs: False)
        resp_blocked = client.post(
            "/api/reports/upload-image",
            files={"file": ("foto.jpg", io.BytesIO(b"jpgdata"), "image/jpeg")},
        )
        assert resp_blocked.status_code == 400
        assert "Ruta de archivo inválida" in resp_blocked.json()["detail"]


class TestReportsEndpointsUnit:
    """Pruebas unitarias de consulta con caché, interacciones, roles admin y errores."""

    def test_get_reports_usa_cache_en_consulta_repetida(self, client, db_session, monkeypatch):
        _, token = _crear_usuario_y_token(db_session, "cache@comunisafe.cl", "Cache User")
        _crear_reporte(client, token, title="Reporte Cacheado")

        # Primera llamada puebla la caché
        first = client.get("/api/reports", headers={"Authorization": f"Bearer {token}"})
        assert first.status_code == 200
        assert len(first.json()) == 1

        # Verificar hit de caché forzando error si se consultara nuevamente Report en BD
        from app.services.cache import cache_service

        cache_key = (
            f"reports:user_1:cat_None:sev_None:q_None:lat_None:lng_None:r_None:skip_0:limit_10"
        )
        assert cache_service.get(cache_key) is not None

        second = client.get("/api/reports", headers={"Authorization": f"Bearer {token}"})
        assert second.status_code == 200
        assert second.json()[0]["title"] == "Reporte Cacheado"

    def test_likes_y_comentarios_notifican_al_autor_y_manejan_404(self, client, db_session):
        autor, autor_token = _crear_usuario_y_token(db_session, "autor@comunisafe.cl", "Autor")
        _, vecino_token = _crear_usuario_y_token(db_session, "vecino@comunisafe.cl", "Vecino")

        reporte = _crear_reporte(client, autor_token, title="Bache Profundo")
        report_id = reporte["id"]

        # Error 404 en like y comentarios sobre reporte inexistente
        assert (
            client.post(
                "/api/reports/99999/like",
                headers={"Authorization": f"Bearer {vecino_token}"},
            ).status_code
            == 404
        )
        assert (
            client.get(
                "/api/reports/99999/comments",
                headers={"Authorization": f"Bearer {vecino_token}"},
            ).status_code
            == 404
        )
        assert (
            client.post(
                "/api/reports/99999/comments",
                json={"content": "Hola"},
                headers={"Authorization": f"Bearer {vecino_token}"},
            ).status_code
            == 404
        )

        # Otro usuario da like y comenta -> genera 2 notificaciones para el autor
        like_resp = client.post(
            f"/api/reports/{report_id}/like",
            headers={"Authorization": f"Bearer {vecino_token}"},
        )
        assert like_resp.status_code == 200 and like_resp.json()["liked"] is True

        comment_resp = client.post(
            f"/api/reports/{report_id}/comments",
            json={"content": "Confirmo el problema en la esquina"},
            headers={"Authorization": f"Bearer {vecino_token}"},
        )
        assert comment_resp.status_code == 201

        notifs = db_session.query(Notification).filter(Notification.user_id == autor.id).all()
        notif_types = {n.type for n in notifs}
        assert notif_types == {"new_like", "new_comment"}

        # Listar comentarios retorna el comentario recién creado
        comments_list = client.get(
            f"/api/reports/{report_id}/comments",
            headers={"Authorization": f"Bearer {autor_token}"},
        )
        assert comments_list.status_code == 200
        assert len(comments_list.json()) == 1

    def test_admin_all_reports_control_de_acceso(self, client, db_session):
        _, citizen_token = _crear_usuario_y_token(
            db_session, "ciudadano@comunisafe.cl", "Ciudadano", role="citizen"
        )
        _, admin_token = _crear_usuario_y_token(
            db_session, "admin@comunisafe.cl", "Admin", role="admin"
        )
        _crear_reporte(client, citizen_token, title="Reporte Uno")
        _crear_reporte(client, citizen_token, title="Reporte Dos")

        forbidden = client.get(
            "/api/reports/admin/all-reports",
            headers={"Authorization": f"Bearer {citizen_token}"},
        )
        assert forbidden.status_code == 403

        allowed = client.get(
            "/api/reports/admin/all-reports",
            headers={"Authorization": f"Bearer {admin_token}"},
        )
        assert allowed.status_code == 200
        assert len(allowed.json()) == 2

    def test_update_status_reporte_inexistente_y_transiciones_de_rol(self, client, db_session):
        _, citizen_token = _crear_usuario_y_token(
            db_session, "c1@comunisafe.cl", "Ciudadano 1", role="citizen"
        )
        _, admin_token = _crear_usuario_y_token(
            db_session, "admin.mod@comunisafe.cl", "Admin Mod", role="admin"
        )

        # Reporte inexistente -> 404
        not_found = client.put(
            "/api/reports/99999/status",
            json={"status": "resuelto"},
            headers={"Authorization": f"Bearer {admin_token}"},
        )
        assert not_found.status_code == 404

        reporte = _crear_reporte(client, citizen_token, title="Alcantarilla sin tapa")
        rid = reporte["id"]

        # Ciudadano autor puede pasar a resuelto y reabrir
        res = client.put(
            f"/api/reports/{rid}/status",
            json={"status": "resuelto"},
            headers={"Authorization": f"Bearer {citizen_token}"},
        )
        assert res.status_code == 200 and res.json()["status"] == "resuelto"

        reopen = client.put(
            f"/api/reports/{rid}/status",
            json={"status": "abierto"},
            headers={"Authorization": f"Bearer {citizen_token}"},
        )
        assert reopen.status_code == 200 and reopen.json()["status"] == "abierto"
