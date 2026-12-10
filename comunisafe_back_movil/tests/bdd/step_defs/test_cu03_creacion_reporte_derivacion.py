"""Definiciones de pasos BDD para CU-03: Creación de reporte y derivación municipal."""

from pytest_bdd import parsers, scenarios, when

scenarios("../features/cu03_creacion_reporte_derivacion.feature")


@when(
    parsers.parse(
        '"{email}" crea un reporte con título "{title}", descripción "{description}", categoría "{category}", severidad "{severity}", latitud {lat:f}, longitud {lng:f} y dirección "{address}"'
    )
)
def step_create_report(client, context, email, title, description, category, severity, lat, lng, address):
    token = context["tokens"][email]
    response = client.post(
        "/api/reports",
        json={
            "title": title,
            "description": description,
            "category": category,
            "severity": severity,
            "latitude": lat,
            "longitude": lng,
            "address": address,
            "image_urls": [],
        },
        headers={"Authorization": f"Bearer {token}"},
    )
    context["response"] = response
    if response.status_code == 201:
        context["reports"][title] = response.json()


@when(
    parsers.parse(
        'un usuario no autenticado intenta crear un reporte con título "{title}", descripción "{description}", categoría "{category}", severidad "{severity}", latitud {lat:f} y longitud {lng:f}'
    )
)
def step_create_report_unauthenticated(client, context, title, description, category, severity, lat, lng):
    context["response"] = client.post(
        "/api/reports",
        json={
            "title": title,
            "description": description,
            "category": category,
            "severity": severity,
            "latitude": lat,
            "longitude": lng,
            "image_urls": [],
        },
    )


@when(
    parsers.parse(
        '"{email}" envía un reporte con carga útil incompleta sin título ni coordenadas'
    )
)
def step_create_report_incomplete(client, context, email):
    token = context["tokens"][email]
    context["response"] = client.post(
        "/api/reports",
        json={"description": "Faltan campos obligatorios"},
        headers={"Authorization": f"Bearer {token}"},
    )
