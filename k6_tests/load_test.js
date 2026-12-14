import http from "k6/http";
import { check, sleep } from "k6";

export const options = {
  stages: [
    { duration: "15s", target: 10 }, // Rampa de subida a 10 VUs
    { duration: "30s", target: 25 }, // Carga sostenida: 25 VUs concurrentes
    { duration: "15s", target: 0 },  // Rampa de bajada
  ],
  thresholds: {
    http_req_duration: ["p(95)<500"], // El 95% de las peticiones debe responder en < 500ms
    http_req_failed: ["rate<0.01"],   // Tasa de error menor al 1%
  },
};

const BASE_URL = "http://127.0.0.1:8000";

export function setup() {
  const loginRes = http.post(`${BASE_URL}/api/auth/login`, {
    username: "citizen@comunisafe.cl",
    password: "password123",
  });

  check(loginRes, {
    "Login inicial exitoso (200)": (r) => r.status === 200,
  });

  return { token: loginRes.json("access_token") };
}

export default function (data) {
  const params = {
    headers: {
      Authorization: `Bearer ${data.token}`,
    },
  };

  // 1. Consultar feed cercano (ejercita filtro Haversine + caché)
  const feedRes = http.get(
    `${BASE_URL}/api/reports?lat=-38.735&lng=-72.590&radius_km=5&limit=20`,
    params
  );
  check(feedRes, {
    "GET /api/reports -> 200": (r) => r.status === 200,
  });

  sleep(0.5);

  // 2. Consultar detalle de un reporte
  const detailRes = http.get(`${BASE_URL}/api/reports/1`, params);
  check(detailRes, {
    "GET /api/reports/1 -> 200": (r) => r.status === 200,
  });

  sleep(0.5);

  // 3. Consultar notificaciones del usuario
  const notifRes = http.get(`${BASE_URL}/api/notifications`, params);
  check(notifRes, {
    "GET /api/notifications -> 200": (r) => r.status === 200,
  });

  sleep(1);
}
