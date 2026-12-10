# ComuniSafe - Backend (App Móvil)

Este repositorio contiene la API del Backend de **ComuniSafe** orientada a la aplicación móvil (ciudadanos), desarrollada en **FastAPI (Python)**. Esta API procesa el reporte de incidentes vecinales, me gusta, comentarios y despacho de notificaciones a los dispositivos de los ciudadanos.

---

## 📐 Estilo Arquitectónico y Estructura
El backend móvil está diseñado bajo una **Arquitectura en Capas (Layered Architecture)**, separando de forma clara las responsabilidades:

1. **Capa de API/Exposición (Presentation Layer)**:
   * **Archivos**: `app/routers/` (ej: `auth.py`, `reports.py`) y `app/schemas.py`.
   * **Función**: Define los endpoints REST, gestiona la autenticación mediante JWT y valida/serializa las peticiones usando esquemas Pydantic.
2. **Capa de Lógica de Negocio (Service Layer)**:
   * **Archivos**: Carpeta `app/services/` (ej: `cache.py`).
   * **Función**: Ejecuta las reglas de negocio críticas, integraciones con APIs externas y control de caché.
3. **Capa de Acceso a Datos y Modelado (Data Access Layer)**:
   * **Archivos**: `app/models.py` y `app/database.py`.
   * **Función**: Mapea las tablas SQL mediante el ORM SQLAlchemy y maneja el ciclo de vida de las conexiones y sesiones de base de datos.

---

## 🛠️ Requisitos de Instalación
* [Python 3.10+](https://www.python.org/)
* [pip](https://pip.pypa.gl/en/stable/) (Administrador de paquetes de Python)
* Entorno virtual de Python (`venv`)

---

## 🚀 Instalación y Ejecución Local

1. **Clonar el repositorio**:
   ```bash
   git clone -b develop https://gitlab.com/dci-project/arqsoft-dci/proyectos/1s2026/comuni-safe/comunisafe_back_movil.git
   cd comunisafe_back_movil
   ```

2. **Crear y activar el entorno virtual**:
   * En Windows:
     ```bash
     python -m venv .venv
     .venv\Scripts\activate
     ```
   * En macOS/Linux:
     ```bash
     python -m venv .venv
     source .venv/bin/activate
     ```

3. **Instalar dependencias**:
   ```bash
   pip install -r requirements.txt
   ```

4. **Iniciar el servidor de desarrollo**:
   ```bash
   uvicorn main:app --reload
   ```
   * La API estará disponible localmente en: `http://localhost:8000`
   * Documentación interactiva autogenerada (Swagger UI) en: `http://localhost:8000/docs`

---

## ⚙️ Configuración y Variables de Entorno
El servidor carga las configuraciones desde variables de entorno. Puedes crear un archivo `.env` en la raíz para desarrollo:

```env
# Configuración de Base de Datos (Por defecto usa SQLite si no se definen)
DB_USER=comunisafe_user
DB_PASSWORD=comunisafe_password
DB_NAME=comunisafe_db
DB_HOST=localhost

# Configuración de Seguridad y JWT
SECRET_KEY=tusuperclavejwtsecreta
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30
```

---

## 🧪 Pruebas Automatizadas
El proyecto incluye un conjunto de pruebas unitarias integradas:
* **Ejecutar pruebas locales**:
  ```bash
  python -m pytest
  ```
  *(Las pruebas validan la creación de usuarios, la lógica de autenticación por tokens, y la persistencia de datos).*

---

## 🐳 Docker y Despliegue en Producción
El backend cuenta con soporte nativo de Docker para despliegue consistente.

* **Ejecutar contenedor local**:
  ```bash
  docker compose up -d --build
  ```

---

## 🚀 Despliegue Automatizado (CI/CD)
El flujo en GitLab CI/CD (`.gitlab-ci.yml`) consta de:
1. **Fase de Test**: Corre las pruebas automáticas con `pytest`.
2. **Fase de Build**: Valida la sintaxis Python mediante `compileall`.
3. **Fase de Deploy**:
   * **Rama `develop`**: Despliega automáticamente en la VPS de desarrollo (`200.13.4.213`).
   * **Rama `main`**: Despliega automáticamente en la instancia de AWS EC2 de producción.
