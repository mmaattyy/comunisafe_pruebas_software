describe("Pruebas E2E - ComuniSafe API", () => {
  const login = (email, password) => {
    cy.log(`Iniciando sesión como: ${email}`);
    return cy
      .request({
        method: "POST",
        url: "/api/auth/login",
        form: true,
        body: {
          username: email,
          password: password,
        },
      })
      .then((res) => {
        expect(res.status).to.eq(200);
        expect(res.body).to.have.property("access_token");
        return res.body.access_token;
      });
  };

  it("Escenario 1: Crear reporte crítico con derivación municipal y notificaciones automáticas", () => {
    login("citizen@comunisafe.cl", "password123").then((citizenToken) => {
      const tituloReporte = `Fuga de gas E2E ${Date.now()}`;
      cy.wait(1000);

      cy.log("1. Creando reporte con severidad CRÍTICA...");
      cy.request({
        method: "POST",
        url: "/api/reports",
        headers: { Authorization: `Bearer ${citizenToken}` },
        body: {
          title: tituloReporte,
          description: "Fuerte olor a gas en vía pública reportado mediante prueba E2E.",
          latitude: -38.736,
          longitude: -72.591,
          address: "Av. Caupolicán 450, Temuco",
          category: "Seguridad",
          severity: "critico",
          image_urls: [],
        },
      }).then((createRes) => {
        expect(createRes.status).to.eq(201);
        expect(createRes.body.status).to.eq("derivado_muni");
        expect(createRes.body.municipality_ticket).to.be.a("string").and.not.be.empty;
        cy.log(`Derivado automáticamente - Folio: ${createRes.body.municipality_ticket}`);
        cy.wait(1500);

        const reportId = createRes.body.id;

        cy.log("2. Verificando persistencia en base de datos...");
        cy.request({
          method: "GET",
          url: `/api/reports/${reportId}`,
          headers: { Authorization: `Bearer ${citizenToken}` },
        }).then((detailRes) => {
          expect(detailRes.status).to.eq(200);
          expect(detailRes.body.id).to.eq(reportId);
          expect(detailRes.body.status).to.eq("derivado_muni");
        });
        cy.wait(1200);

        cy.log("3. Validando notificación de alerta en vecino cercano (Carlos)...");
        login("carlos@comunisafe.cl", "password123").then((neighborToken) => {
          cy.request({
            method: "GET",
            url: "/api/notifications",
            headers: { Authorization: `Bearer ${neighborToken}` },
          }).then((notifRes) => {
            expect(notifRes.status).to.eq(200);
            const alerta = notifRes.body.find((n) => n.related_report_id === reportId);
            expect(alerta).to.exist;
            expect(alerta.type).to.eq("critical_alert");
            cy.log(`Alerta recibida: ${alerta.title}`);
          });
          cy.wait(1500);
        });
      });
    });
  });

  it("Escenario 2: Editar estado de reporte como administrador y notificar al autor", () => {
    login("citizen@comunisafe.cl", "password123").then((citizenToken) => {
      const tituloReporte = `Luminaria dañada E2E ${Date.now()}`;
      cy.wait(1000);

      cy.log("1. Ciudadano registra reporte normal (estado: abierto)...");
      cy.request({
        method: "POST",
        url: "/api/reports",
        headers: { Authorization: `Bearer ${citizenToken}` },
        body: {
          title: tituloReporte,
          description: "Poste de luz apagado en intersección residencial.",
          latitude: -38.735,
          longitude: -72.590,
          address: "Calle Manuel Montt 820, Temuco",
          category: "Calles",
          severity: "normal",
          image_urls: [],
        },
      }).then((createRes) => {
        expect(createRes.status).to.eq(201);
        expect(createRes.body.status).to.eq("abierto");
        const reportId = createRes.body.id;
        cy.wait(1200);

        cy.log("2. Administrador actualiza el estado a RESUELTO...");
        login("admin@comunisafe.cl", "adminpassword").then((adminToken) => {
          cy.request({
            method: "PUT",
            url: `/api/reports/${reportId}/status`,
            headers: { Authorization: `Bearer ${adminToken}` },
            body: { status: "resuelto" },
          }).then((updateRes) => {
            expect(updateRes.status).to.eq(200);
            expect(updateRes.body.status).to.eq("resuelto");
            cy.wait(1200);

            cy.log("3. Confirmando estado en BD y notificación al ciudadano autor...");
            cy.request({
              method: "GET",
              url: `/api/reports/${reportId}`,
              headers: { Authorization: `Bearer ${citizenToken}` },
            }).then((checkRes) => {
              expect(checkRes.body.status).to.eq("resuelto");
            });

            cy.request({
              method: "GET",
              url: "/api/notifications",
              headers: { Authorization: `Bearer ${citizenToken}` },
            }).then((notifRes) => {
              const notifEstado = notifRes.body.find(
                (n) => n.related_report_id === reportId && n.type === "report_status"
              );
              expect(notifEstado).to.exist;
              expect(notifEstado.body).to.include("resuelto");
              cy.log(`Notificación entregada: ${notifEstado.body}`);
            });
            cy.wait(1500);
          });
        });
      });
    });
  });

  it("Escenario 3: Intentar crear reporte sin datos mínimos obligatorios ni autenticación", () => {
    login("citizen@comunisafe.cl", "password123").then((citizenToken) => {
      cy.wait(1000);

      cy.log("1. Consultando conteo inicial de reportes...");
      cy.request({
        method: "GET",
        url: "/api/reports?limit=100",
        headers: { Authorization: `Bearer ${citizenToken}` },
      }).then((initialRes) => {
        const totalInicial = initialRes.body.length;
        cy.log(`Total inicial de reportes: ${totalInicial}`);
        cy.wait(1200);

        cy.log("2. Enviando payload incompleto (esperando 422)...");
        cy.request({
          method: "POST",
          url: "/api/reports",
          headers: { Authorization: `Bearer ${citizenToken}` },
          failOnStatusCode: false,
          body: {
            address: "Dirección sin datos obligatorios",
          },
        }).then((invalidRes) => {
          expect(invalidRes.status).to.eq(422);
          expect(invalidRes.body).to.have.property("detail");
        });
        cy.wait(1200);

        cy.log("3. Enviando petición sin token JWT (esperando 401)...");
        cy.request({
          method: "POST",
          url: "/api/reports",
          failOnStatusCode: false,
          body: {
            title: "Reporte sin auth",
            description: "Intento no autorizado",
            latitude: -38.735,
            longitude: -72.590,
            category: "Calles",
            severity: "normal",
          },
        }).then((unauthRes) => {
          expect(unauthRes.status).to.eq(401);
        });
        cy.wait(1200);

        cy.log("4. Verificando que no se creó ningún registro en BD...");
        cy.request({
          method: "GET",
          url: "/api/reports?limit=100",
          headers: { Authorization: `Bearer ${citizenToken}` },
        }).then((finalRes) => {
          expect(finalRes.body.length).to.eq(totalInicial);
          cy.log(`Total final intacto: ${finalRes.body.length} reportes`);
        });
        cy.wait(1500);
      });
    });
  });
});
