# ComuniSafe - Backend (Web)

Este repositorio contiene la API del Backend de **ComuniSafe**, desarrollada con FastAPI (Python), SQLite y soporte para roles de usuario y notificaciones.

## Requisitos
- Python 3.10+
- Entorno virtual (venv)

## Instalación y Configuración
1. Crear un entorno virtual:
   ```bash
   python -m venv .venv
   ```
2. Activar el entorno virtual:
   - En Windows: `.venv\Scripts\activate`
   - En macOS/Linux: `source .venv/bin/activate`
3. Instalar las dependencias:
   ```bash
   pip install -r requirements.txt
   ```

## Ejecución del Servidor
Para iniciar el servidor local de desarrollo:
```bash
uvicorn main:app --reload
```
La API estará disponible en `http://127.0.0.1:8000` y la documentación interactiva (Swagger UI) en `http://127.0.0.1:8000/docs`.

## Pruebas
Para ejecutar las pruebas automatizadas:
```bash
pytest
```
