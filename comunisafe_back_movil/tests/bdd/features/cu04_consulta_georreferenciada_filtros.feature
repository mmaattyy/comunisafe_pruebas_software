# language: es
Característica: CU-04 Consulta georreferenciada Haversine y filtros de reportes
  Como ciudadano autenticado en ComuniSafe
  Quiero consultar reportes filtrando por radio geográfico Haversine, categoría, severidad, texto y paginación
  Para visualizar los incidentes relevantes cercanos a mi ubicación

  Antecedentes:
    Dado que existe un usuario verificado y autenticado como "consultor@comunisafe.cl" con contraseña "Password123!"
    Y existen los siguientes reportes registrados por "consultor@comunisafe.cl":
      | titulo                       | descripcion                              | categoria | severidad | latitud | longitud |
      | Bache en Av. Alemania        | Hoyo profundo frente al mall             | Calles    | high      | -38.731 | -72.598  |
      | Luminaria apagada en centro  | Poste de luz sin funcionamiento          | Seguridad | critical  | -38.737 | -72.591  |
      | Microbasural en sector norte | Acumulación de residuos domiciliarios    | Basura    | medium    | -38.715 | -72.591  |
      | Bache menor en Santiago      | Grieta en pavimento lejos de Temuco      | Calles    | high      | -33.448 | -70.669  |

  Escenario: Consulta georreferenciada Haversine retorna solo reportes dentro del radio indicado
    Cuando "consultor@comunisafe.cl" consulta reportes alrededor de latitud -38.737 y longitud -72.591 con radio 2.0 km
    Entonces la respuesta tiene código de estado 200
    Y la lista de reportes retornada tiene exactamente 2 elementos
    Y la lista de reportes contiene los títulos "Luminaria apagada en centro" y "Bache en Av. Alemania"
    Y la lista de reportes no contiene el título "Bache menor en Santiago"

  Escenario: Filtrado combinado por categoría, severidad y texto de búsqueda
    Cuando "consultor@comunisafe.cl" consulta reportes filtrando por categoría "Calles", severidad "high" y búsqueda "mall"
    Entonces la respuesta tiene código de estado 200
    Y la lista de reportes retornada tiene exactamente 1 elementos
    Y el primer reporte retornado tiene título "Bache en Av. Alemania"

  Escenario: Paginación de reportes mediante parámetros skip y limit
    Cuando "consultor@comunisafe.cl" consulta reportes con skip 1 y limit 2
    Entonces la respuesta tiene código de estado 200
    Y la lista de reportes retornada tiene exactamente 2 elementos

  Escenario: Consulta georreferenciada sin coincidencias en radio reducido devuelve lista vacía
    Cuando "consultor@comunisafe.cl" consulta reportes alrededor de latitud -41.469 y longitud -72.942 con radio 1.0 km
    Entonces la respuesta tiene código de estado 200
    Y la lista de reportes retornada tiene exactamente 0 elementos

  Escenario: Error al consultar reportes sin autenticación o con paginación inválida
    Cuando un usuario no autenticado consulta la lista de reportes
    Entonces la respuesta tiene código de estado 401
    Cuando "consultor@comunisafe.cl" consulta reportes con skip -1 y limit 0
    Entonces la respuesta tiene código de estado 422

  Escenario: Error al consultar el detalle de un reporte inexistente
    Cuando "consultor@comunisafe.cl" consulta el detalle del reporte con id 99999
    Entonces la respuesta tiene código de estado 404
    Y el detalle de error es "Reporte no encontrado"
