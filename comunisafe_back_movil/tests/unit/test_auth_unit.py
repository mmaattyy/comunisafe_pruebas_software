"""Pruebas unitarias granulares para autenticación, JWT y control de roles."""

from datetime import timedelta

import pytest
from fastapi import HTTPException
from jose import jwt

from app.auth import (
    create_access_token,
    get_current_admin,
    get_current_user,
    get_password_hash,
    verify_password,
)
from app.config import settings
from app.models import User


def _crear_usuario(
    db_session,
    email: str = "usuario@comunisafe.cl",
    password: str = "ClaveSegura123!",
    role: str = "citizen",
    is_verified: bool = True,
) -> User:
    """Crea un usuario directamente en la base de datos de pruebas."""
    user = User(
        email=email,
        password_hash=get_password_hash(password),
        full_name="Usuario Prueba",
        role=role,
        is_verified=is_verified,
        verification_code=None if is_verified else "112233",
    )
    db_session.add(user)
    db_session.commit()
    db_session.refresh(user)
    return user


class TestPasswordAndJWT:
    """Pruebas sobre hashing de contraseñas y generación/validación de JWT."""

    def test_hash_y_verificacion_contrasena(self):
        hashed = get_password_hash("MiPasswordSegura!")
        assert hashed != "MiPasswordSegura!"
        assert verify_password("MiPasswordSegura!", hashed) is True
        assert verify_password("Incorrecta", hashed) is False

    def test_create_access_token_con_expiracion_explicita(self):
        token = create_access_token(
            data={"sub": "demo@comunisafe.cl", "id": 1, "role": "citizen"},
            expires_delta=timedelta(minutes=5),
        )
        payload = jwt.decode(token, settings.SECRET_KEY, algorithms=[settings.ALGORITHM])
        assert payload["sub"] == "demo@comunisafe.cl"
        assert payload["id"] == 1
        assert payload["role"] == "citizen"
        assert "exp" in payload

    def test_get_current_user_token_valido(self, db_session):
        user = _crear_usuario(db_session, email="activo@comunisafe.cl")
        token = create_access_token({"sub": user.email, "id": user.id, "role": user.role})
        resolved = get_current_user(token=token, db=db_session)
        assert resolved.id == user.id
        assert resolved.email == "activo@comunisafe.cl"

    def test_get_current_user_token_sin_claims_requeridos(self, db_session):
        token = create_access_token({"role": "citizen"})
        with pytest.raises(HTTPException) as exc_info:
            get_current_user(token=token, db=db_session)
        assert exc_info.value.status_code == 401

    def test_get_current_user_token_invalido_o_expirado(self, db_session):
        with pytest.raises(HTTPException) as exc_info:
            get_current_user(token="token.jwt.corrupto", db=db_session)
        assert exc_info.value.status_code == 401

        expired_token = create_access_token(
            {"sub": "exp@comunisafe.cl", "id": 99, "role": "citizen"},
            expires_delta=timedelta(minutes=-1),
        )
        with pytest.raises(HTTPException) as exc_exp:
            get_current_user(token=expired_token, db=db_session)
        assert exc_exp.value.status_code == 401

    def test_get_current_user_inexistente_en_bd(self, db_session):
        token = create_access_token({"sub": "fantasma@comunisafe.cl", "id": 9999, "role": "citizen"})
        with pytest.raises(HTTPException) as exc_info:
            get_current_user(token=token, db=db_session)
        assert exc_info.value.status_code == 401

    def test_get_current_admin_control_de_rol(self, db_session):
        citizen = _crear_usuario(db_session, email="ciudadano@comunisafe.cl", role="citizen")
        with pytest.raises(HTTPException) as exc_info:
            get_current_admin(current_user=citizen)
        assert exc_info.value.status_code == 403

        admin = _crear_usuario(db_session, email="admin.jefe@comunisafe.cl", role="admin")
        assert get_current_admin(current_user=admin).id == admin.id


class TestAuthRouterUnit:
    """Pruebas unitarias sobre bordes y validaciones del router de autenticación."""

    def test_forgot_password_correo_no_registrado_retorna_mensaje_generico(self, client):
        resp = client.post("/api/auth/forgot-password", json={"email": "no.existe@comunisafe.cl"})
        assert resp.status_code == 200
        assert "código de recuperación" in resp.json()["message"]

    def test_verify_email_codigo_maestro_y_error(self, client, db_session):
        _crear_usuario(db_session, email="maestro@comunisafe.cl", is_verified=False)

        bad_resp = client.post(
            "/api/auth/verify-email",
            json={"email": "maestro@comunisafe.cl", "code": "999999"},
        )
        assert bad_resp.status_code == 400

        ok_resp = client.post(
            "/api/auth/verify-email",
            json={"email": "maestro@comunisafe.cl", "code": "123456"},
        )
        assert ok_resp.status_code == 200

    def test_reset_password_con_codigo_maestro(self, client, db_session):
        _crear_usuario(db_session, email="reset@comunisafe.cl", password="OldPassword1!")
        resp = client.post(
            "/api/auth/reset-password",
            json={
                "email": "reset@comunisafe.cl",
                "code": "123456",
                "new_password": "NewPassword2!",
            },
        )
        assert resp.status_code == 200

        login_resp = client.post(
            "/api/auth/login",
            data={"username": "reset@comunisafe.cl", "password": "NewPassword2!"},
        )
        assert login_resp.status_code == 200
