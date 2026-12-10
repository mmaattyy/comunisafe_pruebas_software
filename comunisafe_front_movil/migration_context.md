# Contexto de Migración: React Native a Flutter (ComuniSafe)

Este archivo sirve como referencia interna para el mapeo de archivos, componentes y lógica entre el proyecto original de React Native y el nuevo proyecto Flutter.

## Correspondencia de Módulos y Lógica de Negocio

| Elemento React Native (Expo) | Equivalente en Flutter (Dart) | Descripción / Librerías |
| --- | --- | --- |
| `src/state/AppDataContext.tsx` | `lib/providers/app_data_provider.dart` | Estado global usando `provider` para manejar reportes, likes, comentarios, autenticación y perfil de usuario. |
| `src/theme/ThemeProvider.tsx` | `lib/providers/theme_provider.dart` | Tema global (Light/Dark) persistido mediante `shared_preferences`. |
| `src/services/geocoding.ts` | `lib/services/geocoding_service.dart` | Búsqueda y geocodificación inversa mediante llamadas HTTP a la API Komoot Photon. |
| `src/data/mockData.ts` | `lib/models/mock_data.dart` | Modelos de datos (`Report`, `Comment`, `UserProfile`, `ActivityNotification`) y listas estáticas iniciales. |
| `src/utils/app.ts` | `lib/config/utils.dart` o funciones helper | Cálculos de distancias geográficas, obtención de iniciales y formateo de tiempo relativo. |

## Correspondencia de Componentes de Interfaz de Usuario (UI)

| Componente React Native | Widget Flutter | Librerías / Implementación en Flutter |
| --- | --- | --- |
| `AppButton.tsx` | `lib/widgets/app_button.dart` | `ElevatedButton` estilizado con variantes primary y secondary. |
| `AppTextInput.tsx` | `lib/widgets/app_text_input.dart` | `TextField` decorado con bordes suaves, etiquetas y prefijos de iconos. |
| `AppLogo.tsx` | `lib/widgets/app_logo.dart` | Contenedor circular/redondeado con icono y gradiente. |
| `AuthorBadge.tsx` | `lib/widgets/author_badge.dart` | Fila con iniciales del autor en contenedor de gradiente, nombre y nivel de reputación. |
| `BottomSheetModal.tsx` | `lib/widgets/bottom_sheet_modal.dart` | Envoltorio sobre `showModalBottomSheet` nativo de Flutter. |
| `CommunityMapCard.tsx` | `lib/widgets/community_map_card.dart` | Tarjeta del mapa principal utilizando `google_maps_flutter` para renderizar marcadores de incidentes con colores de severidad. |
| `ImageCarousel.tsx` | `lib/widgets/image_carousel.dart` | Visualizador de imágenes deslizable horizontalmente (`PageView`). |
| `ReportCard.tsx` | `lib/widgets/report_card.dart` | Card con portada, título, ubicación, badges de severidad, likes y comentarios. |
| `ReportLocationPicker.tsx` | `lib/widgets/report_location_picker.dart` | Componente de selección que muestra buscador Photon y opción de mapa interactivo. |

## Correspondencia de Pantallas (Screens)

| Pantalla React Native | Pantalla Flutter | Notas de UI |
| --- | --- | --- |
| `LoginScreen.tsx` | `lib/screens/login_screen.dart` | Login con gradiente de fondo, campos de email/password, logo y botón de acceso. |
| `RegisterScreen.tsx` | `lib/screens/register_screen.dart` | Registro de usuario con campos similares. |
| `HomeScreen.tsx` | `lib/screens/home_screen.dart` | Feed principal de reportes, botón de búsqueda, filtros y mapa expandible. |
| `TrendingScreen.tsx` | `lib/screens/trending_screen.dart` | Resumen de incidentes urgentes, panel de categorías en barra horizontal e informe de tendencias. |
| `CreateReportScreen.tsx` | `lib/screens/create_report_screen.dart` | Formulario de creación con carga de hasta 5 fotos (`image_picker`), inputs y selección de coordenadas. |
| `AlertsScreen.tsx` | `lib/screens/alerts_screen.dart` | Panel de alertas de emergencia y notificaciones con tabs interactivos y dismissible. |
| `ProfileScreen.tsx` | `lib/screens/profile_screen.dart` | Perfil del usuario, barra de nivel de reputación y lista de publicaciones del autor. |
| `SettingsScreen.tsx` | `lib/screens/settings_screen.dart` | Interruptores para cambiar tema claro/oscuro y activar notificaciones push. |
| `ReportDetailScreen.tsx` | `lib/screens/report_detail_screen.dart` | Detalle completo de incidente, carrusel de fotos, mapa estático/interactivo y comentarios. |
| `ReportLocationMapScreen.tsx` | `lib/screens/report_location_map_screen.dart` | Mapa de pantalla completa para ver la coordenada exacta del incidente. |
