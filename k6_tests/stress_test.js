import http from "k6/http";
import { check, sleep } from "k6";

export const options = {
  stages: [
    { duration: "15s", target: 20 },  // Carga base
    { duration: "20s", target: 60 },  // Carga alta
    { duration: "25s", target: 120 }, // Pico de estrés (120 VUs simultáneos escribiendo y leyendo)
    { duration: "15s", target: 0 },   // Recuperación
  ],
  thresholds: {
    http_req_duration: ["p(95)<1500"], // Umbral de tolerancia en estrés: p95 < 1.5s
    http_req_failed: ["rate<0.05"],    // Tolerancia de fallos < 5%
  },
};

const BASE_URL = "http://127.0.0.1:8000";

export function setup() {
  const loginRes = http.post(`${BASE_URL}/api/auth/login`, {
    username: "citizen@comunisafe.cl",
    password: "password123",
  });
  return { token: loginRes.json("access_token") };
}

export default function (data) {
  const jsonParams = {
    headers: {
      Authorization: `Bearer ${data.token}`,
      "Content-Type": "application/json",
    },
  };

  // 1. Consulta del listado (cache miss frecuente por escrituras concurrentes)
  const listRes = http.get(`${BASE_URL}/api/reports?limit=20`, jsonParams);
  check(listRes, {
    "Estrés GET /api/reports -> 200": (r) => r.status === 200,
  });

  // 2. Escritura concurrente en SQLite + invalidación de caché
  const payload = JSON.stringify({
    title: `Reporte Estrés VU-${__VU} Iter-${__ITER}`,
    description: "Prueba de estrés concurrente sobre endpoint de creación de reportes.",
    latitude: -38.735 + (__VU % 10) * 0.001,
    longitude: -72.590 - (__VU % 10) * 0.001,
    address: "Sector Centro, Temuco",
    category: "Calles",
    severity: "normal",
    image_urls: [],
  });

  const createRes = http.post(`${BASE_URL}/api/reports`, payload, jsonParams);
  check(createRes, {
    "Estrés POST /api/reports -> 201": (r) => r.status === 201,
  });

  sleep(0.3);
}
