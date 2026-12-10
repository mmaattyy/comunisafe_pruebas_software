# ComuniSafe - Frontend (App Móvil)

Este repositorio contiene la aplicación móvil de **ComuniSafe**, desarrollada en **Flutter (Dart)**. Esta aplicación está diseñada para los ciudadanos (vecinos) de la comunidad, permitiéndoles reportar incidentes, comentar y recibir alertas locales.

---

## 📐 Estilo Arquitectónico y Estructura
La aplicación móvil se organiza mediante una estructura orientada a **Separación de Capas con Gestor de Estado (Provider Pattern)**:
* **Presentación (UI Layer)**: Vistas y componentes visuales en `lib/screens/` y `lib/widgets/`.
* **Capa de Control de Estado (ViewModel/Providers)**: Ubicada en `lib/providers/` (ej: `app_data_provider.dart`), maneja la reactividad de la aplicación y notifica los cambios a la interfaz.
* **Capa de Servicios y API (Data Layer)**: `lib/services/api_service.dart` maneja las solicitudes HTTP/JSON y las cabeceras de autorización de forma centralizada.
* **Modelos de Dominio**: Clases de datos estructuradas en `lib/models/`.

---

## 🛠️ Requisitos de Instalación
* [Flutter SDK](https://docs.flutter.dev/get-started/install) (Versión 3.10 o superior)
* [Dart SDK](https://dart.dev/get-started) (Incluido con Flutter)
* Simulador/Emulador de Android (Android Studio) o iOS (Xcode, solo macOS) o un dispositivo físico configurado en modo depuración.

---

## 🚀 Instalación y Ejecución Local

1. **Clonar el repositorio**:
   ```bash
   git clone -b develop https://gitlab.com/dci-project/arqsoft-dci/proyectos/1s2026/comuni-safe/comunisafe_front_movil.git
   cd comunisafe_front_movil
   ```

2. **Instalar paquetes y dependencias**:
   ```bash
   flutter pub get
   ```

3. **Ejecutar en modo de desarrollo**:
   Asegúrate de tener un emulador encendido o un celular conectado y ejecuta:
   ```bash
   flutter run
   ```

---

## ⚙️ Configuración de URL del Servidor (Base URL)
La aplicación móvil se conecta al backend a través de la dirección especificada en `lib/services/api_service.dart`. 

* **Para compilar apuntando a la VPS de Desarrollo**:
  El código tiene por defecto la dirección `http://200.13.4.213/api/movil`. Solo necesitas ejecutar `flutter run`.
  
* **Para compilar apuntando a otro servidor (ej. AWS EC2)**:
  Puedes inyectar la URL deseada durante la compilación usando `--dart-define`:
  ```bash
  flutter run --dart-define=API_URL=http://<IP_DE_TU_EC2>/api/movil
  ```

---

## 📲 Compilación del APK (Android)
Para generar el archivo instalable `.apk` listo para producción o distribución de pruebas:

1. Ejecuta el comando de compilación en modo release (inyectando la URL del backend correspondiente si difiere de la por defecto):
   ```bash
   flutter build apk --release --dart-define=API_URL=http://<SERVER_IP>/api/movil
   ```
2. El archivo resultante se generará en la ruta:
   `build/app/outputs/flutter-apk/app-release.apk`
3. Puedes copiar este archivo e instalarlo en cualquier dispositivo Android real.
