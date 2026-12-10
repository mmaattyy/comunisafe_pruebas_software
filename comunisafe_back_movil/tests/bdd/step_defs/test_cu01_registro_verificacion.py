"""Definiciones de pasos BDD para CU-01: Registro y verificación de cuenta."""

from pytest_bdd import given, parsers, scenarios, then, when

from app.models import User

scenarios("../features/cu01_registro_verificacion.feature")


@given(parsers.parse('que no existe una cuenta registrada con el correo "{email}"'))
def step_no_existing_account(db_session_factory, email):
    with db_session_factory() as db:
        assert db.query(User).filter(User.email == email).first() is None


@when(
    parsers.parse(
        'envío una solicitud de registro con correo "{email}", nombre "{full_name}" y contraseña "{password}"'
    )
)
def step_send_register_request(client, context, email, full_name, password):
    context["response"] = client.post(
        "/api/auth/register",
        json={"email": email, "full_name": full_name, "password": password},
    )


@when(
    parsers.parse(
        'intento iniciar sesión con "{email}" y contraseña "{password}" antes de verificar'
    )
)
def step_login_before_verify(client, context, email, password):
    context["response"] = client.post(
        "/api/auth/login",
        data={"username": email, "password": password},
    )


@when(
    parsers.parse('verifico la cuenta "{email}" utilizando su código de verificación almacenado')
)
def step_verify_with_stored_code(client, db_session_factory, context, email):
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        assert user is not None and user.verification_code is not None
        code = user.verification_code

    context["response"] = client.post(
        "/api/auth/verify-email",
        json={"email": email, "code": code},
    )


@when(parsers.parse('verifico la cuenta "{email}" con el código "{code}"'))
def step_verify_with_explicit_code(client, context, email, code):
    context["response"] = client.post(
        "/api/auth/verify-email",
        json={"email": email, "code": code},
    )


@then(parsers.parse('el usuario creado tiene rol "{role}" y estado de verificación falso'))
def step_check_created_user_role(context, role):
    body = context["response"].json()
    assert body["role"] == role
    assert body["is_verified"] is False


@then(
    parsers.parse(
        'la cuenta "{email}" tiene un código de verificación de 6 dígitos generado en base de datos'
    )
)
def step_check_verification_code_generated(db_session_factory, email):
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        assert user is not None
        assert user.verification_code is not None
        assert len(user.verification_code) == 6
        assert user.verification_code.isdigit()


@then(parsers.parse('la cuenta "{email}" figura verificada en la base de datos'))
def step_check_account_verified(db_session_factory, email):
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        assert user is not None
        assert user.is_verified is True
        assert user.verification_code is None


@then(parsers.parse('la cuenta "{email}" continúa sin verificarse en la base de datos'))
def step_check_account_still_unverified(db_session_factory, email):
    with db_session_factory() as db:
        user = db.query(User).filter(User.email == email).first()
        assert user is not None
        assert user.is_verified is False
