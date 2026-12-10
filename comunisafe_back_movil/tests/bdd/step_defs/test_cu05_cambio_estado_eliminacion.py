"""Definiciones de pasos BDD para CU-05: Cambio de estado según rol y eliminación."""

from pytest_bdd import given, parsers, scenarios, when

scenarios("../features/cu05_cambio_estado_eliminacion.feature")


@given(
    parsers.parse(
        'el usuario "{email}" tiene un reporte creado llamado "{title}" con severidad "{severity}" en latitud {lat:f} y longitud {lng:f}'
    )
)
def step_create_initial_report(client, context, email, title, severity, lat, lng):
    token = context["tokens"][email]
    response = client.post(
        "/api/reports",
        json={
            "title": title,
            "description": f"Descripción de {title}",
            "category": "Iluminación",
            "severity": severity,
            "latitude": lat,
            "longitude": lng,
            "image_urls": [],
        },
        headers={"Authorization": f"Bearer {token}"},
    )
    assert response.status_code == 201, f"Error al crear reporte inicial: {response.text}"
    context["reports"][title] = response.json()


@when(parsers.parse('"{email}" cambia el estado del reporte "{title}" a "{status}"'))
def step_change_report_status(client, context, email, title, status):
    token = context["tokens"][email]
    report_id = context["reports"][title]["id"]
    context["response"] = client.put(
        f"/api/reports/{report_id}/status",
        json={"status": status},
        headers={"Authorization": f"Bearer {token}"},
    )


@when(parsers.parse('"{email}" elimina el reporte "{title}"'))
def step_delete_report_by_title(client, context, email, title):
    token = context["tokens"][email]
    report_id = context["reports"][title]["id"]
    context["response"] = client.delete(
        f"/api/reports/{report_id}",
        headers={"Authorization": f"Bearer {token}"},
    )


@when(parsers.parse('"{email}" consulta el detalle del reporte "{title}"'))
def step_get_report_detail_by_title(client, context, email, title):
    token = context["tokens"][email]
    report_id = context["reports"][title]["id"]
    context["response"] = client.get(
        f"/api/reports/{report_id}",
        headers={"Authorization": f"Bearer {token}"},
    )


@when(parsers.parse('"{email}" elimina el reporte con id {report_id:d}'))
def step_delete_report_by_id(client, context, email, report_id):
    token = context["tokens"][email]
    context["response"] = client.delete(
        f"/api/reports/{report_id}",
        headers={"Authorization": f"Bearer {token}"},
    )
