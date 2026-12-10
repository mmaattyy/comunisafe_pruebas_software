"""Pruebas de integración para flujo completo de autenticación, perfil y notificaciones."""

from app.models import Notification, User
from app.services.cache import cache_service


def _registrar_verificar_y_loguear(
    client, db_session_factory, email: str, full_name: str, password: str
) -> tuple[int, str]:
    """Ejecuta el flujo completo registro -> código BD -> verificación -> login JWT."""
    reg_resp = client.post(
        "/api/auth/register",
        json={"email": email, "full_name": full_name, "password": password},
    )
    assert reg_resp.status_code == 201
    user_data = reg_resp.json()
    assert user_data["is_verified"] is False

    # Leer el código de verificación real persistido en SQLite
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        assert user is not None
        assert user.verification_code is not None
        code = user.verification_code
        user_id = user.id

    # Login antes de verificar debe fallar con 403
    login_unverified = client.post(
        "/api/auth/login",
        data={"username": email, "password": password},
    )
    assert login_unverified.status_code == 403

    # Verificar email con el código almacenado en BD
    verify_resp = client.post(
        "/api/auth/verify-email",
        json={"email": email, "code": code},
    )
    assert verify_resp.status_code == 200

    with db_session_factory() as db:
        verified_user = db.query(User).filter(User.id == user_id).first()
        assert verified_user.is_verified is True
        assert verified_user.verification_code is None

    # Login JWT tras verificación
    login_resp = client.post(
        "/api/auth/login",
        data={"username": email, "password": password},
    )
    assert login_resp.status_code == 200
    token = login_resp.json()["access_token"]
    return user_id, token


def test_integracion_flujo_completo_auth_perfil_y_notificaciones(client, db_session_factory):
    """Valida la interacción real entre Auth, Users, Reports, Cache, Notifications y SQLite."""
    # 1. Registro, verificación en BD y login JWT del usuario principal y un segundo vecino
    user_id, user_token = _registrar_verificar_y_loguear(
        client, db_session_factory, "vecino.uno@comunisafe.cl", "Vecino Uno", "ClaveSegura1!"
    )
    _, actor_token = _registrar_verificar_y_loguear(
        client, db_session_factory, "vecino.dos@comunisafe.cl", "Vecino Dos", "ClaveSegura2!"
    )

    user_headers = {"Authorization": f"Bearer {user_token}"}
    actor_headers = {"Authorization": f"Bearer {actor_token}"}

    # 2. Poblar caché de perfil público y verificar invalidación tras actualizar perfil
    public_profile_before = client.get(f"/api/users/{user_id}")
    assert public_profile_before.status_code == 200
    assert cache_service.get(f"users:profile:{user_id}") is not None

    update_resp = client.put(
        "/api/users/profile",
        json={
            "full_name": "Vecino Uno Actualizado",
            "bio": "Monitor activo de mi barrio",
            "location": "Temuco Centro",
            "latitude": -38.735,
            "longitude": -72.590,
            "notifications_enabled": True,
            "notification_radius_km": 5.0,
        },
        headers=user_headers,
    )
    assert update_resp.status_code == 200
    updated_json = update_resp.json()
    assert updated_json["full_name"] == "Vecino Uno Actualizado"
    assert updated_json["latitude"] == -38.735
    assert updated_json["longitude"] == -72.590
    assert updated_json["notification_radius_km"] == 5.0
    # La caché del perfil debe haberse invalidado al editar
    assert cache_service.get(f"users:profile:{user_id}") is None

    # Verificar persistencia real en BD tras la transacción de perfil
    with db_session_factory() as db:
        db_user = db.query(User).filter(User.id == user_id).first()
        assert db_user.full_name == "Vecino Uno Actualizado"
        assert db_user.location == "Temuco Centro"
        assert db_user.notification_radius_km == 5.0

    # 3. Generación real de notificaciones en BD mediante interacciones y alerta crítica cercana
    report_resp = client.post(
        "/api/reports",
        json={
            "title": "Bache en esquina",
            "description": "Hoyo peligroso para bicicletas",
            "latitude": -38.735,
            "longitude": -72.590,
            "category": "Calles",
            "severity": "medium",
            "image_urls": [],
        },
        headers=user_headers,
    )
    assert report_resp.status_code == 201
    report_id = report_resp.json()["id"]

    # Like, comentario y reporte crítico cercano por Vecino Dos -> generan 3 notificaciones
    assert client.post(f"/api/reports/{report_id}/like", headers=actor_headers).status_code == 200
    assert (
        client.post(
            f"/api/reports/{report_id}/comments",
            json={"content": "También pasé por ahí hoy."},
            headers=actor_headers,
        ).status_code
        == 201
    )
    critical_resp = client.post(
        "/api/reports",
        json={
            "title": "Árbol caído en calzada",
            "description": "Bloqueo total de la vía",
            "latitude": -38.736,
            "longitude": -72.591,
            "category": "Seguridad",
            "severity": "critical",
            "image_urls": [],
        },
        headers=actor_headers,
    )
    assert critical_resp.status_code == 201

    # 4. Consultar notificaciones y verificar estado inicial en BD
    notifs_resp = client.get("/api/notifications", headers=user_headers)
    assert notifs_resp.status_code == 200
    notifs = notifs_resp.json()
    assert len(notifs) == 3
    assert {n["type"] for n in notifs} == {"new_like", "new_comment", "critical_alert"}
    assert all(n["is_read"] is False for n in notifs)

    first_notif_id = notifs[0]["id"]
    second_notif_id = notifs[1]["id"]

    # Aislamiento entre usuarios: otro usuario no puede leer/borrar la notificación ajena
    assert (
        client.put(
            f"/api/notifications/{first_notif_id}/read",
            headers=actor_headers,
        ).status_code
        == 404
    )
    assert (
        client.delete(
            f"/api/notifications/{first_notif_id}",
            headers=actor_headers,
        ).status_code
        == 404
    )

    # 5. Lectura individual de notificación y verificación en BD
    read_one = client.put(f"/api/notifications/{first_notif_id}/read", headers=user_headers)
    assert read_one.status_code == 200
    assert read_one.json()["is_read"] is True

    with db_session_factory() as db:
        n1 = db.query(Notification).filter(Notification.id == first_notif_id).first()
        n2 = db.query(Notification).filter(Notification.id == second_notif_id).first()
        assert n1.is_read is True
        assert n2.is_read is False

    # 6. Lectura masiva de notificaciones y verificación en BD
    read_all = client.put("/api/notifications/read-all", headers=user_headers)
    assert read_all.status_code == 200

    with db_session_factory() as db:
        unread_count = (
            db.query(Notification)
            .filter(Notification.user_id == user_id, Notification.is_read == False)
            .count()
        )
        assert unread_count == 0

    # 7. Eliminación de notificación y verificación en API y BD
    del_resp = client.delete(f"/api/notifications/{first_notif_id}", headers=user_headers)
    assert del_resp.status_code == 200

    after_del = client.get("/api/notifications", headers=user_headers)
    assert after_del.status_code == 200
    assert len(after_del.json()) == 2
    assert all(n["id"] != first_notif_id for n in after_del.json())

    with db_session_factory() as db:
        assert (
            db.query(Notification).filter(Notification.id == first_notif_id).first() is None
        )
        assert db.query(Notification).filter(Notification.user_id == user_id).count() == 2
