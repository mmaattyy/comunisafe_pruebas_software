"""Definiciones de pasos BDD para CU-02: Login y recuperación de contraseña."""

from pytest_bdd import parsers, scenarios, then, when

from app.models import User

scenarios("../features/cu02_login_recuperacion.feature")


@when(parsers.parse('inicio sesión con correo "{email}" y contraseña "{password}"'))
def step_login(client, context, email, password):
    response = client.post(
        "/api/auth/login",
        data={"username": email, "password": password},
    )
    context["response"] = response
    if response.status_code == 200:
        token = response.json()["access_token"]
        context["tokens"][email] = token
        context["last_token"] = token


@when("consulto el perfil del usuario autenticado con el token obtenido")
def step_get_profile(client, context):
    token = context["last_token"]
    context["response"] = client.get(
        "/api/users/profile",
        headers={"Authorization": f"Bearer {token}"},
    )


@when(parsers.parse('solicito recuperación de contraseña para el correo "{email}"'))
def step_forgot_password(client, context, email):
    context["response"] = client.post(
        "/api/auth/forgot-password",
        json={"email": email},
    )


@when(
    parsers.parse(
        'restablezco la contraseña de "{email}" usando su token almacenado y la nueva contraseña "{new_password}"'
    )
)
def step_reset_password_with_stored_token(client, db_session_factory, context, email, new_password):
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        assert user is not None and user.reset_token is not None
        code = user.reset_token

    context["response"] = client.post(
        "/api/auth/reset-password",
        json={"email": email, "code": code, "new_password": new_password},
    )


@when(
    parsers.parse(
        'restablezco la contraseña de "{email}" con el código "{code}" y la nueva contraseña "{new_password}"'
    )
)
def step_reset_password_with_code(client, context, email, code, new_password):
    context["response"] = client.post(
        "/api/auth/reset-password",
        json={"email": email, "code": code, "new_password": new_password},
    )


@then(parsers.parse('la respuesta incluye un token de acceso de tipo "{token_type}"'))
def step_check_token_response(context, token_type):
    body = context["response"].json()
    assert "access_token" in body and len(body["access_token"]) > 0
    assert body["token_type"] == token_type


@then(
    parsers.parse(
        'el perfil retornado corresponde al correo "{email}" y nombre "{full_name}"'
    )
)
def step_check_profile(context, email, full_name):
    body = context["response"].json()
    assert body["email"] == email
    assert body["full_name"] == full_name


@then(
    parsers.parse(
        'la cuenta "{email}" tiene un token de recuperación generado en base de datos'
    )
)
def step_check_reset_token(db_session_factory, email):
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        assert user is not None
        assert user.reset_token is not None
        assert len(user.reset_token) == 6
        assert user.reset_token.isdigit()
