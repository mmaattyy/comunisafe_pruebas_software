"""Pruebas unitarias granulares para SimpleCache, correo SMTP y cliente municipal."""

import smtplib
from unittest.mock import MagicMock

import httpx
import pytest

from app.config import settings
from app.services.cache import SimpleCache
from app.services.email import send_password_reset_email, send_verification_email
from app.services.municipality_client import dispatch_report_to_municipality


class TestSimpleCacheUnit:
    """Pruebas unitarias sobre almacenamiento, expiración por TTL e invalidación de caché."""

    def test_set_get_y_clave_inexistente(self):
        cache = SimpleCache(default_ttl=10)
        assert cache.get("no_existe") is None
        cache.set("reports:1", {"id": 1})
        assert cache.get("reports:1") == {"id": 1}

    def test_expiracion_ttl_elimina_entrada(self, monkeypatch):
        tiempo_actual = 1000.0
        monkeypatch.setattr("app.services.cache.time.time", lambda: tiempo_actual)

        cache = SimpleCache(default_ttl=15)
        cache.set("reports:expira", "valor_temporal", ttl=5)
        assert cache.get("reports:expira") == "valor_temporal"

        # Avanzar el reloj más allá del TTL para verificar expiración y limpieza
        tiempo_actual = 1006.0
        assert cache.get("reports:expira") is None
        assert "reports:expira" not in cache._cache

    def test_invalidate_prefix_y_invalidate_all(self):
        cache = SimpleCache(default_ttl=30)
        cache.set("reports:1", "r1")
        cache.set("reports:2", "r2")
        cache.set("users:1", "u1")

        cache.invalidate_prefix("reports:")
        assert cache.get("reports:1") is None
        assert cache.get("reports:2") is None
        assert cache.get("users:1") == "u1"

        cache.invalidate_all()
        assert cache.get("users:1") is None


class TestEmailServiceUnit:
    """Pruebas unitarias sobre envío SMTP (TLS, SSL) y fallbacks de correo."""

    def test_sin_credenciales_smtp_usa_simulacion(self, monkeypatch):
        monkeypatch.setattr(settings, "SMTP_USER", "")
        monkeypatch.setattr(settings, "SMTP_PASSWORD", "")
        smtp_mock = MagicMock()
        monkeypatch.setattr("app.services.email.smtplib.SMTP", smtp_mock)

        send_verification_email("vecino@comunisafe.cl", "123456")
        send_password_reset_email("vecino@comunisafe.cl", "654321")
        smtp_mock.assert_not_called()

    def test_envio_smtp_con_starttls(self, monkeypatch):
        monkeypatch.setattr(settings, "SMTP_USER", "bot@comunisafe.cl")
        monkeypatch.setattr(settings, "SMTP_PASSWORD", "secret")
        monkeypatch.setattr(settings, "SMTP_USE_SSL", False)

        server_instance = MagicMock()
        smtp_cls = MagicMock(return_value=server_instance)
        monkeypatch.setattr("app.services.email.smtplib.SMTP", smtp_cls)

        send_verification_email("vecino@comunisafe.cl", "111222")
        send_password_reset_email("vecino@comunisafe.cl", "333444")

        assert smtp_cls.call_count == 2
        assert server_instance.starttls.call_count == 2
        assert server_instance.login.call_count == 2
        assert server_instance.sendmail.call_count == 2
        assert server_instance.quit.call_count == 2

    def test_envio_smtp_con_ssl(self, monkeypatch):
        monkeypatch.setattr(settings, "SMTP_USER", "bot@comunisafe.cl")
        monkeypatch.setattr(settings, "SMTP_PASSWORD", "secret")
        monkeypatch.setattr(settings, "SMTP_USE_SSL", True)

        ssl_instance = MagicMock()
        smtp_ssl_cls = MagicMock(return_value=ssl_instance)
        monkeypatch.setattr("app.services.email.smtplib.SMTP_SSL", smtp_ssl_cls)

        send_verification_email("vecino@comunisafe.cl", "555666")
        send_password_reset_email("vecino@comunisafe.cl", "777888")

        assert smtp_ssl_cls.call_count == 2
        ssl_instance.starttls.assert_not_called()
        assert ssl_instance.login.call_count == 2
        assert ssl_instance.sendmail.call_count == 2
        assert ssl_instance.quit.call_count == 2

    def test_fallback_cuando_falla_servidor_smtp(self, monkeypatch):
        monkeypatch.setattr(settings, "SMTP_USER", "bot@comunisafe.cl")
        monkeypatch.setattr(settings, "SMTP_PASSWORD", "secret")
        monkeypatch.setattr(settings, "SMTP_USE_SSL", False)
        monkeypatch.setattr(
            "app.services.email.smtplib.SMTP",
            MagicMock(side_effect=smtplib.SMTPException("Error de conexión SMTP")),
        )

        # No debe propagar la excepción hacia el flujo principal
        send_verification_email("vecino@comunisafe.cl", "999000")
        send_password_reset_email("vecino@comunisafe.cl", "000999")


class TestMunicipalityClientUnit:
    """Pruebas unitarias sobre despacho municipal exitoso y fallback ante fallos de red."""

    @pytest.mark.asyncio
    async def test_dispatch_exitoso_retorna_ticket(self, monkeypatch):
        async def mock_post(*args, **kwargs):
            return httpx.Response(
                status_code=201,
                request=httpx.Request("POST", settings.MUNICIPALITY_API_URL),
            )

        monkeypatch.setattr("app.services.municipality_client.httpx.AsyncClient.post", mock_post)

        ticket = await dispatch_report_to_municipality(
            report_id=10,
            title="Semáforo apagado",
            description="Cruce peligroso",
            category="Seguridad",
            latitude=-38.735,
            longitude=-72.590,
            address="Av. Alemania 100",
            severity="critical",
            reporter_name="Ana Torres",
            reporter_email="ana@comunisafe.cl",
        )
        assert ticket.startswith("MUNI-TICKET-")
        assert len(ticket) == len("MUNI-TICKET-") + 6

    @pytest.mark.asyncio
    async def test_dispatch_fallback_cuando_servidor_no_disponible(self, monkeypatch):
        async def mock_post_error(*args, **kwargs):
            raise httpx.ConnectError("Servidor municipal caído")

        monkeypatch.setattr(
            "app.services.municipality_client.httpx.AsyncClient.post",
            mock_post_error,
        )

        ticket = await dispatch_report_to_municipality(
            report_id=11,
            title="Fuga de agua",
            description="Rotura de matriz",
            category="Calles",
            latitude=-38.737,
            longitude=-72.591,
            address="Centro",
            severity="critico",
            reporter_name="Carlos",
            reporter_email="carlos@comunisafe.cl",
        )
        assert ticket.startswith("MUNI-TICKET-")
