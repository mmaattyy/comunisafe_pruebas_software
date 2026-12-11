from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
import smtplib

from app.config import settings


def _build_code_email_html(heading: str, intro_paragraphs: list[str], code: str, footer_note: str) -> str:
    """Construye el cuerpo HTML compartido para correos transaccionales con código de 6 dígitos."""
    intro_html = "\n".join(f"<p>{paragraph}</p>" for paragraph in intro_paragraphs)
    return f"""
    <html>
      <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; background-color: #f9f9f9; padding: 20px;">
        <div style="max-width: 600px; margin: 0 auto; background-color: #ffffff; padding: 30px; border: 1px solid #e5e7eb; border-radius: 12px; box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1);">
          <h2 style="color: #4F46E5; text-align: center; margin-bottom: 24px;">{heading}</h2>
          <p>Hola,</p>
          {intro_html}
          <div style="background-color: #F3F4F6; text-align: center; padding: 15px; border-radius: 8px; font-size: 28px; font-weight: bold; letter-spacing: 6px; margin: 24px 0; color: #1F2937; border: 1px solid #e5e7eb;">
            {code}
          </div>
          <hr style="border: 0; border-top: 1px solid #e5e7eb; margin: 24px 0;" />
          <p style="font-size: 11px; color: #9CA3AF; text-align: center;">
            {footer_note}
          </p>
        </div>
      </body>
    </html>
    """


def _send_smtp_email(to_email: str, subject: str, html_body: str, code: str, purpose: str) -> None:
    """Envía un correo HTML vía SMTP o registra simulación en consola cuando falta configuración."""
    print("\n" + "=" * 80)
    print(f"[EMAIL SIMULATION] Código de {purpose} para {to_email}: {code}")
    print("=" * 80 + "\n")

    if not settings.SMTP_USER or not settings.SMTP_PASSWORD:
        print("[WARNING] SMTP no configurado. Se usó el código simulado en la consola.")
        return

    message = MIMEMultipart("alternative")
    message["Subject"] = subject
    message["From"] = settings.SMTP_SENDER
    message["To"] = to_email
    message.attach(MIMEText(html_body, "html", "utf-8"))

    try:
        if settings.SMTP_USE_SSL:
            server = smtplib.SMTP_SSL(settings.SMTP_SERVER, settings.SMTP_PORT)
        else:
            server = smtplib.SMTP(settings.SMTP_SERVER, settings.SMTP_PORT)
            server.starttls()

        server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
        server.sendmail(settings.SMTP_SENDER, to_email, message.as_string())
        server.quit()
        print(f"[EMAIL] Correo de {purpose} enviado con éxito a {to_email}")
    except (smtplib.SMTPException, OSError) as exc:
        print(f"[EMAIL ERROR] No se pudo enviar el correo de {purpose} a {to_email}: {exc}")
        print(f"[DEVELOPMENT INFO] Usa el código de {purpose}: {code}")


def send_verification_email(to_email: str, code: str) -> None:
    """Envía el código de verificación de cuenta al usuario recién registrado."""
    body = _build_code_email_html(
        heading="¡Bienvenido a ComuniSafe!",
        intro_paragraphs=[
            "Gracias por registrarte en nuestra plataforma de reporte ciudadano.",
            "Para activar tu cuenta y poder ingresar, introduce el siguiente código de verificación de 6 dígitos:",
            "Este código tiene un único uso y es necesario para activar tu perfil.",
        ],
        code=code,
        footer_note="Si no has intentado crear una cuenta en ComuniSafe, por favor ignora este correo.",
    )
    _send_smtp_email(
        to_email=to_email,
        subject="Verifica tu cuenta en ComuniSafe",
        html_body=body,
        code=code,
        purpose="verificación",
    )


def send_password_reset_email(to_email: str, code: str) -> None:
    """Envía el código de recuperación para restablecer la contraseña del usuario."""
    body = _build_code_email_html(
        heading="Recuperación de Contraseña",
        intro_paragraphs=[
            "Hemos recibido una solicitud para restablecer la contraseña de tu cuenta en ComuniSafe.",
            "Para continuar, introduce el siguiente código de recuperación de 6 dígitos en la aplicación móvil:",
            "Este código tiene un único uso y es necesario para redefinir tu contraseña.",
        ],
        code=code,
        footer_note="Si no has solicitado recuperar tu contraseña, por favor ignora este correo. Tu contraseña actual no cambiará.",
    )
    _send_smtp_email(
        to_email=to_email,
        subject="Recupera tu contraseña en ComuniSafe",
        html_body=body,
        code=code,
        purpose="recuperación",
    )
