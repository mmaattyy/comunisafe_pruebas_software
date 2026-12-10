# language: es
Característica: CU-03 Creación de reporte con derivación municipal por severidad crítica
  Como ciudadano autenticado en ComuniSafe
  Quiero crear reportes de incidentes urbanos
  Para que los casos de severidad crítica sean derivados automáticamente a la municipalidad y alerten a vecinos cercanos

  Escenario: Creación exitosa de un reporte con severidad normal sin derivación municipal
    Dado que existe un usuario verificado y autenticado como "autor@comunisafe.cl" con contraseña "Password123!"
    Cuando "autor@comunisafe.cl" crea un reporte con título "Bache en calle principal", descripción "Hoyo profundo en la calzada", categoría "Calles", severidad "medium", latitud -38.735, longitud -72.590 y dirección "Av. Alemania 500"
    Entonces la respuesta tiene código de estado 201
    Y el reporte retornado tiene estado "abierto" y sin folio municipal
    Y el usuario "autor@comunisafe.cl" tiene 0 notificaciones registradas

  Escenario: Creación de reporte con severidad "critical" genera derivación municipal y alertas cercanas
    Dado que existe un usuario verificado y autenticado como "reportero@comunisafe.cl" con contraseña "Password123!"
    Y existe un vecino verificado "vecino.cercano@comunisafe.cl" ubicado en latitud -38.736 y longitud -72.591 con radio de notificación 5.0 km y alertas activadas
    Y existe un vecino verificado "vecino.lejano@comunisafe.cl" ubicado en latitud -33.448 y longitud -70.669 con radio de notificación 5.0 km y alertas activadas
    Y existe un vecino verificado "vecino.silenciado@comunisafe.cl" ubicado en latitud -38.735 y longitud -72.590 con radio de notificación 10.0 km y alertas desactivadas
    Cuando "reportero@comunisafe.cl" crea un reporte con título "Semáforo caído en cruce", descripción "Riesgo inminente de accidente", categoría "Seguridad", severidad "critical", latitud -38.735, longitud -72.590 y dirección "Av. Caupolicán 100"
    Entonces la respuesta tiene código de estado 201
    Y el reporte retornado tiene estado "derivado_muni" y un folio municipal con prefijo "MUNI-TICKET-"
    Y el usuario "reportero@comunisafe.cl" recibe una notificación de tipo "municipal_dispatch" con título "Incidencia Derivada de Inmediato"
    Y el usuario "vecino.cercano@comunisafe.cl" recibe una notificación de tipo "critical_alert" con título "¡Alerta Crítica en tu zona!"
    Y el usuario "vecino.lejano@comunisafe.cl" tiene 0 notificaciones registradas
    Y el usuario "vecino.silenciado@comunisafe.cl" tiene 0 notificaciones registradas

  Escenario: Creación de reporte con severidad "critico" en español también activa la derivación municipal
    Dado que existe un usuario verificado y autenticado como "emergencia@comunisafe.cl" con contraseña "Password123!"
    Cuando "emergencia@comunisafe.cl" crea un reporte con título "Fuga de gas en vía pública", descripción "Fuerte olor a gas en esquina", categoría "Seguridad", severidad "critico", latitud -38.737, longitud -72.591 y dirección "Plaza Aníbal Pinto"
    Entonces la respuesta tiene código de estado 201
    Y el reporte retornado tiene estado "derivado_muni" y un folio municipal con prefijo "MUNI-TICKET-"
    Y el usuario "emergencia@comunisafe.cl" recibe una notificación de tipo "municipal_dispatch" con título "Incidencia Derivada de Inmediato"

  Escenario: Error al crear reporte sin autenticación
    Cuando un usuario no autenticado intenta crear un reporte con título "Poste sin luz", descripción "Calle oscura", categoría "Iluminación", severidad "high", latitud -38.735 y longitud -72.590
    Entonces la respuesta tiene código de estado 401

  Escenario: Error de validación al crear reporte con datos obligatorios faltantes
    Dado que existe un usuario verificado y autenticado como "incompleto@comunisafe.cl" con contraseña "Password123!"
    Cuando "incompleto@comunisafe.cl" envía un reporte con carga útil incompleta sin título ni coordenadas
    Entonces la respuesta tiene código de estado 422
