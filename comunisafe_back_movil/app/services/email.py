import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
from app.config import settings

def send_verification_email(to_email: str, code: str):
    # Imprimir siempre el código en la consola del backend para desarrollo
    print("\n" + "="*80)
    print(f"[EMAIL SIMULATION] Código de verificación para {to_email}: {code}")
    print("="*80 + "\n")
    
    if not settings.SMTP_USER or not settings.SMTP_PASSWORD:
        print(f"[WARNING] SMTP no configurado. Se usó el código simulado en la consola.")
        return
    subject = "Verifica tu cuenta en ComuniSafe"
    
    # Cuerpo del correo en HTML con diseño premium adaptado
    body = f"""
    <html>
      <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; background-color: #f9f9f9; padding: 20px;">
        <div style="max-width: 600px; margin: 0 auto; background-color: #ffffff; padding: 30px; border: 1px solid #e5e7eb; border-radius: 12px; box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1);">
          <h2 style="color: #4F46E5; text-align: center; margin-bottom: 24px;">¡Bienvenido a ComuniSafe!</h2>
          <p>Hola,</p>
          <p>Gracias por registrarte en nuestra plataforma de reporte ciudadano.</p>
          <p>Para activar tu cuenta y poder ingresar, por favor introduce el siguiente código de verificación de 6 dígitos en la aplicación móvil:</p>
          <div style="background-color: #F3F4F6; text-align: center; padding: 15px; border-radius: 8px; font-size: 28px; font-weight: bold; letter-spacing: 6px; margin: 24px 0; color: #1F2937; border: 1px solid #e5e7eb;">
            {code}
          </div>
          <p>Este código tiene un único uso y es necesario para activar tu perfil.</p>
          <hr style="border: 0; border-top: 1px solid #e5e7eb; margin: 24px 0;" />
          <p style="font-size: 11px; color: #9CA3AF; text-align: center;">
            Si no has intentado crear una cuenta en ComuniSafe, por favor ignora este correo.
          </p>
        </div>
      </body>
    </html>
    """
    message = MIMEMultipart("alternative")
    message["Subject"] = subject
    message["From"] = settings.SMTP_SENDER
    message["To"] = to_email
    
    html_part = MIMEText(body, "html", "utf-8")
    message.attach(html_part)
    try:
        if settings.SMTP_USE_SSL:
            server = smtplib.SMTP_SSL(settings.SMTP_SERVER, settings.SMTP_PORT)
        else:
            server = smtplib.SMTP(settings.SMTP_SERVER, settings.SMTP_PORT)
            server.starttls()
            
        server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
        server.sendmail(settings.SMTP_SENDER, to_email, message.as_string())
        server.quit()
        print(f"[EMAIL] Correo de verificación enviado con éxito a {to_email}")
    except Exception as e:
        print(f"[EMAIL ERROR] No se pudo enviar el correo a {to_email}: {e}")
        print(f"[DEVELOPMENT INFO] Usa el código de verificación: {code}")

def send_password_reset_email(to_email: str, code: str):
    # Imprimir siempre el código en la consola del backend para desarrollo
    print("\n" + "="*80)
    print(f"[EMAIL SIMULATION] Código de recuperación de contraseña para {to_email}: {code}")
    print("="*80 + "\n")
    
    if not settings.SMTP_USER or not settings.SMTP_PASSWORD:
        print(f"[WARNING] SMTP no configurado. Se usó el código simulado en la consola.")
        return
    subject = "Recupera tu contraseña en ComuniSafe"
    
    # Cuerpo del correo en HTML con diseño premium adaptado
    body = f"""
    <html>
      <body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; background-color: #f9f9f9; padding: 20px;">
        <div style="max-width: 600px; margin: 0 auto; background-color: #ffffff; padding: 30px; border: 1px solid #e5e7eb; border-radius: 12px; box-shadow: 0 4px 6px -1px rgba(0, 0, 0, 0.1);">
          <h2 style="color: #4F46E5; text-align: center; margin-bottom: 24px;">Recuperación de Contraseña</h2>
          <p>Hola,</p>
          <p>Hemos recibido una solicitud para restablecer la contraseña de tu cuenta en ComuniSafe.</p>
          <p>Para continuar, por favor introduce el siguiente código de recuperación de 6 dígitos en la aplicación móvil:</p>
          <div style="background-color: #F3F4F6; text-align: center; padding: 15px; border-radius: 8px; font-size: 28px; font-weight: bold; letter-spacing: 6px; margin: 24px 0; color: #1F2937; border: 1px solid #e5e7eb;">
            {code}
          </div>
          <p>Este código tiene un único uso y es necesario para redefinir tu contraseña.</p>
          <hr style="border: 0; border-top: 1px solid #e5e7eb; margin: 24px 0;" />
          <p style="font-size: 11px; color: #9CA3AF; text-align: center;">
            Si no has solicitado recuperar tu contraseña, por favor ignora este correo. Tu contraseña actual no cambiará.
          </p>
        </div>
      </body>
    </html>
    """
    message = MIMEMultipart("alternative")
    message["Subject"] = subject
    message["From"] = settings.SMTP_SENDER
    message["To"] = to_email
    
    html_part = MIMEText(body, "html", "utf-8")
    message.attach(html_part)
    try:
        if settings.SMTP_USE_SSL:
            server = smtplib.SMTP_SSL(settings.SMTP_SERVER, settings.SMTP_PORT)
        else:
            server = smtplib.SMTP(settings.SMTP_SERVER, settings.SMTP_PORT)
            server.starttls()
            
        server.login(settings.SMTP_USER, settings.SMTP_PASSWORD)
        server.sendmail(settings.SMTP_SENDER, to_email, message.as_string())
        server.quit()
        print(f"[EMAIL] Correo de recuperación enviado con éxito a {to_email}")
    except Exception as e:
        print(f"[EMAIL ERROR] No se pudo enviar el correo de recuperación a {to_email}: {e}")
        print(f"[DEVELOPMENT INFO] Usa el código de recuperación: {code}")
