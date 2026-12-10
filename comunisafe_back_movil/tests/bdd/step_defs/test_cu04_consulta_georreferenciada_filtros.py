"""Definiciones de pasos BDD para CU-04: Consulta georreferenciada Haversine y filtros."""

from pytest_bdd import given, parsers, scenarios, then, when

scenarios("../features/cu04_consulta_georreferenciada_filtros.feature")


@given(parsers.parse('existen los siguientes reportes registrados por "{email}":'))
def step_seed_reports_from_table(client, context, email, datatable):
    token = context["tokens"][email]
    headers = datatable[0]
    for row in datatable[1:]:
        row_data = dict(zip(headers, row))
        response = client.post(
            "/api/reports",
            json={
                "title": row_data["titulo"],
                "description": row_data["descripcion"],
                "category": row_data["categoria"],
                "severity": row_data["severidad"],
                "latitude": float(row_data["latitud"]),
                "longitude": float(row_data["longitud"]),
                "image_urls": [],
            },
            headers={"Authorization": f"Bearer {token}"},
        )
        assert response.status_code == 201, f"Fallo al sembrar reporte: {response.text}"
        context["reports"][row_data["titulo"]] = response.json()


@when(
    parsers.parse(
        '"{email}" consulta reportes alrededor de latitud {lat:f} y longitud {lng:f} con radio {radius:f} km'
    )
)
def step_query_reports_by_radius(client, context, email, lat, lng, radius):
    token = context["tokens"][email]
    context["response"] = client.get(
        "/api/reports",
        params={"lat": lat, "lng": lng, "radius_km": radius, "limit": 50},
        headers={"Authorization": f"Bearer {token}"},
    )


@when(
    parsers.parse(
        '"{email}" consulta reportes filtrando por categoría "{category}", severidad "{severity}" y búsqueda "{search}"'
    )
)
def step_query_reports_with_filters(client, context, email, category, severity, search):
    token = context["tokens"][email]
    context["response"] = client.get(
        "/api/reports",
        params={"category": category, "severity": severity, "search": search},
        headers={"Authorization": f"Bearer {token}"},
    )


@when(parsers.parse('"{email}" consulta reportes con skip {skip:d} y limit {limit:d}'))
def step_query_reports_paginated(client, context, email, skip, limit):
    token = context["tokens"][email]
    context["response"] = client.get(
        "/api/reports",
        params={"skip": skip, "limit": limit},
        headers={"Authorization": f"Bearer {token}"},
    )


@when("un usuario no autenticado consulta la lista de reportes")
def step_query_reports_unauthenticated(client, context):
    context["response"] = client.get("/api/reports")


@when(parsers.parse('"{email}" consulta el detalle del reporte con id {report_id:d}'))
def step_get_report_by_id(client, context, email, report_id):
    token = context["tokens"][email]
    context["response"] = client.get(
        f"/api/reports/{report_id}",
        headers={"Authorization": f"Bearer {token}"},
    )


@then(parsers.parse("la lista de reportes retornada tiene exactamente {count:d} elementos"))
def step_check_reports_count(context, count):
    data = context["response"].json()
    assert isinstance(data, list)
    assert len(data) == count


@then(parsers.parse('la lista de reportes contiene los títulos "{title1}" y "{title2}"'))
def step_check_reports_contain_titles(context, title1, title2):
    titles = {r["title"] for r in context["response"].json()}
    assert title1 in titles
    assert title2 in titles


@then(parsers.parse('la lista de reportes no contiene el título "{title}"'))
def step_check_reports_exclude_title(context, title):
    titles = {r["title"] for r in context["response"].json()}
    assert title not in titles


@then(parsers.parse('el primer reporte retornado tiene título "{title}"'))
def step_check_first_report_title(context, title):
    data = context["response"].json()
    assert len(data) >= 1
    assert data[0]["title"] == title
