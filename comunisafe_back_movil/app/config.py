import os
try:
    from dotenv import load_dotenv
    load_dotenv()
except ImportError:
    pass

class Settings:
    SECRET_KEY: str = os.getenv("SECRET_KEY", "comunisafe_super_secret_key_change_me_in_production")
    ALGORITHM: str = "HS256"
    ACCESS_TOKEN_EXPIRE_MINUTES: int = 60 * 24 * 30  # 30 days

    DATABASE_URL: str = os.getenv("DATABASE_URL", "sqlite:///./comunisafe.db")
    
    # Fictitious municipality endpoint for integration requirements
    MUNICIPALITY_API_URL: str = os.getenv(
        "MUNICIPALITY_API_URL", 
        "https://api.municipalidad.gob.cl/v1/incidencias"
    )

    # Configuración de Servidor de Correo (SMTP)
    SMTP_SERVER: str = os.getenv("SMTP_SERVER", "smtp.gmail.com")
    SMTP_PORT: int = int(os.getenv("SMTP_PORT", "587"))
    SMTP_USER: str = os.getenv("SMTP_USER", "")  # Tu correo/usuario SMTP
    SMTP_PASSWORD: str = os.getenv("SMTP_PASSWORD", "")  # Tu contraseña o API key
    SMTP_SENDER: str = os.getenv("SMTP_SENDER", "no-reply@comunisafe.cl")
    SMTP_USE_SSL: bool = os.getenv("SMTP_USE_SSL", "False").lower() in ("true", "1")

settings = Settings()
