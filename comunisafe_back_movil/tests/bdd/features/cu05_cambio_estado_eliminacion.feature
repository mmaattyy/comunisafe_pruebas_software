# language: es
Característica: CU-05 Cambio de estado según rol admin/citizen y eliminación
  Como administrador o ciudadano autor en ComuniSafe
  Quiero gestionar los cambios de estado y la eliminación de reportes según los permisos de cada rol
  Para mantener el ciclo de vida de los incidentes controlado y seguro

  Antecedentes:
    Dado que existe un usuario verificado y autenticado como "ciudadano.autor@comunisafe.cl" con contraseña "Password123!"
    Y existe un usuario verificado y autenticado como "otro.ciudadano@comunisafe.cl" con contraseña "Password123!"
    Y existe un usuario verificado y autenticado como "admin.gestor@comunisafe.cl" con contraseña "AdminPassword123!"
    Y el usuario "ciudadano.autor@comunisafe.cl" tiene un reporte creado llamado "Poste inclinado" con severidad "high" en latitud -38.735 y longitud -72.590

  Escenario: Administrador deriva un reporte a la municipalidad generando folio y notificando al autor
    Cuando "admin.gestor@comunisafe.cl" cambia el estado del reporte "Poste inclinado" a "derivado_muni"
    Entonces la respuesta tiene código de estado 200
    Y el reporte retornado tiene estado "derivado_muni" y un folio municipal con prefijo "MUNI-TICKET-"
    Y el usuario "ciudadano.autor@comunisafe.cl" recibe una notificación de tipo "report_status" con título "Actualización de estado en tu reporte"

  Escenario: Administrador rechaza un reporte cambiando su estado a "rechazado"
    Cuando "admin.gestor@comunisafe.cl" cambia el estado del reporte "Poste inclinado" a "rechazado"
    Entonces la respuesta tiene código de estado 200
    Y el reporte retornado tiene estado "rechazado"

  Escenario: Ciudadano autor marca su propio reporte como resuelto y notifica a vecinos cercanos
    Dado que existe un vecino verificado "vecino.alerta@comunisafe.cl" ubicado en latitud -38.736 y longitud -72.591 con radio de notificación 5.0 km y alertas activadas
    Cuando "ciudadano.autor@comunisafe.cl" cambia el estado del reporte "Poste inclinado" a "resuelto"
    Entonces la respuesta tiene código de estado 200
    Y el reporte retornado tiene estado "resuelto"
    Y el usuario "vecino.alerta@comunisafe.cl" recibe una notificación de tipo "report_resolved" con título "¡Problema resuelto en tu zona!"

  Escenario: Error cuando un ciudadano autor intenta asignar estados exclusivos de administrador o estado inválido
    Cuando "ciudadano.autor@comunisafe.cl" cambia el estado del reporte "Poste inclinado" a "derivado_muni"
    Entonces la respuesta tiene código de estado 403
    Y el detalle de error contiene "Los ciudadanos solo pueden cambiar el estado"
    Cuando "ciudadano.autor@comunisafe.cl" cambia el estado del reporte "Poste inclinado" a "rechazado"
    Entonces la respuesta tiene código de estado 403
    Cuando "ciudadano.autor@comunisafe.cl" cambia el estado del reporte "Poste inclinado" a "inexistente"
    Entonces la respuesta tiene código de estado 400
    Y el detalle de error contiene "Estado inválido"

  Escenario: Error cuando otro ciudadano distinto al autor intenta cambiar el estado del reporte
    Cuando "otro.ciudadano@comunisafe.cl" cambia el estado del reporte "Poste inclinado" a "resuelto"
    Entonces la respuesta tiene código de estado 403
    Y el detalle de error es "No tienes permiso para modificar el estado de este reporte."

  Escenario: Eliminación exitosa de un reporte por su ciudadano autor
    Cuando "ciudadano.autor@comunisafe.cl" elimina el reporte "Poste inclinado"
    Entonces la respuesta tiene código de estado 200
    Y el mensaje de respuesta es "Reporte eliminado con éxito"
    Cuando "ciudadano.autor@comunisafe.cl" consulta el detalle del reporte "Poste inclinado"
    Entonces la respuesta tiene código de estado 404

  Escenario: Eliminación exitosa de un reporte ajeno por parte de un administrador
    Cuando "admin.gestor@comunisafe.cl" elimina el reporte "Poste inclinado"
    Entonces la respuesta tiene código de estado 200
    Y el mensaje de respuesta es "Reporte eliminado con éxito"

  Escenario: Error cuando otro ciudadano intenta eliminar un reporte ajeno o un reporte no existe
    Cuando "otro.ciudadano@comunisafe.cl" elimina el reporte "Poste inclinado"
    Entonces la respuesta tiene código de estado 403
    Y el detalle de error es "No tiene permisos para eliminar este reporte"
    Cuando "admin.gestor@comunisafe.cl" elimina el reporte con id 99999
    Entonces la respuesta tiene código de estado 404
    Y el detalle de error es "Reporte no encontrado"
