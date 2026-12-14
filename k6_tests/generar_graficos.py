import matplotlib
matplotlib.use("Agg")
import pandas as pd
import matplotlib.pyplot as plt
import numpy as np

plt.rcParams["font.sans-serif"] = "DejaVu Sans"
plt.rcParams["axes.edgecolor"] = "#CBD5E1"
plt.rcParams["axes.linewidth"] = 0.8

def procesar_csv(ruta_csv):
    df = pd.read_csv(ruta_csv, low_memory=False)
    df["timestamp"] = pd.to_numeric(df["timestamp"], errors="coerce")
    df["metric_value"] = pd.to_numeric(df["metric_value"], errors="coerce")
    t0 = df["timestamp"].min()
    df["sec"] = (df["timestamp"] - t0).astype(int)

    dur = df[df["metric_name"] == "http_req_duration"].groupby("sec")["metric_value"].agg(
        avg="mean",
        p95=lambda x: np.percentile(x, 95)
    )
    vus = df[df["metric_name"] == "vus"].groupby("sec")["metric_value"].max()
    reqs = df[df["metric_name"] == "http_reqs"].groupby("sec")["metric_value"].count()
    failed = df[(df["metric_name"] == "http_req_failed") & (df["metric_value"] == 1)].groupby("sec")["metric_value"].count()

    resumen = pd.DataFrame({"avg_ms": dur["avg"], "p95_ms": dur["p95"], "vus": vus, "rps": reqs}).fillna(0)
    resumen["errors"] = failed.reindex(resumen.index, fill_value=0)
    return resumen

load_df = procesar_csv("k6_tests/results/load_results.csv")
stress_df = procesar_csv("k6_tests/results/stress_results.csv")

# --- GRÁFICO 1: PRUEBA DE CARGA ---
fig, ax1 = plt.subplots(figsize=(9, 4.2), dpi=150)
ax1.set_title("Prueba de Carga (25 VUs) — Latencia HTTP vs. Usuarios Virtuales", fontsize=12, fontweight="bold", color="#1E3A5F", pad=12)
ax1.plot(load_df.index, load_df["avg_ms"], color="#2563EB", linewidth=1.8, label="Latencia Promedio (ms)")
ax1.plot(load_df.index, load_df["p95_ms"], color="#0EA5E9", linestyle="--", linewidth=1.5, label="Percentil p(95) (ms)")
ax1.axhline(500, color="#DC2626", linestyle=":", linewidth=1.3, label="Umbral SLA p(95) = 500 ms")
ax1.set_xlabel("Tiempo de ejecución (segundos)", fontsize=9.5)
ax1.set_ylabel("Tiempo de respuesta (ms)", color="#1E3A5F", fontsize=9.5)
ax1.grid(True, linestyle="--", alpha=0.35)

ax2 = ax1.twinx()
ax2.fill_between(load_df.index, load_df["vus"], color="#94A3B8", alpha=0.22, label="Usuarios Virtuales (VUs)")
ax2.set_ylabel("Usuarios Virtuales (VUs)", color="#475569", fontsize=9.5)
ax2.set_ylim(0, 32)

lines1, labels1 = ax1.get_legend_handles_labels()
lines2, labels2 = ax2.get_legend_handles_labels()
ax1.legend(lines1 + lines2, labels1 + labels2, loc="upper left", fontsize=8, frameon=True)
plt.tight_layout()
plt.savefig("k6_tests/results/grafico_1_carga.png")
plt.close()

# --- GRÁFICO 2: PRUEBA DE ESTRÉS ---
fig, ax1 = plt.subplots(figsize=(9, 4.2), dpi=150)
ax1.set_title("Prueba de Estrés (hasta 120 VUs) — Degradación de Latencia y Punto de Quiebre", fontsize=12, fontweight="bold", color="#1E3A5F", pad=12)
ax1.plot(stress_df.index, stress_df["avg_ms"], color="#D97706", linewidth=1.8, label="Latencia Promedio (ms)")
ax1.plot(stress_df.index, stress_df["p95_ms"], color="#DC2626", linestyle="--", linewidth=1.5, label="Percentil p(95) (ms)")
ax1.axhline(1500, color="#7F1D1D", linestyle=":", linewidth=1.3, label="Umbral Estrés p(95) = 1500 ms")
ax1.set_xlabel("Tiempo de ejecución (segundos)", fontsize=9.5)
ax1.set_ylabel("Tiempo de respuesta (ms)", color="#9A3412", fontsize=9.5)
ax1.grid(True, linestyle="--", alpha=0.35)

ax2 = ax1.twinx()
ax2.fill_between(stress_df.index, stress_df["vus"], color="#CBD5E1", alpha=0.3, label="Usuarios Virtuales (VUs)")
err_secs = stress_df[stress_df["errors"] > 0]
if not err_secs.empty:
    ax2.scatter(err_secs.index, err_secs["vus"], color="#DC2626", zorder=5, s=28, label="Segundos con fallos/timeouts")
ax2.set_ylabel("Usuarios Virtuales (VUs)", color="#475569", fontsize=9.5)
ax2.set_ylim(0, 140)

lines1, labels1 = ax1.get_legend_handles_labels()
lines2, labels2 = ax2.get_legend_handles_labels()
ax1.legend(lines1 + lines2, labels1 + labels2, loc="upper left", fontsize=8, frameon=True)
plt.tight_layout()
plt.savefig("k6_tests/results/grafico_2_estres.png")
plt.close()

# --- GRÁFICO 3: COMPARATIVA RESUMEN ---
fig, ax = plt.subplots(figsize=(8.2, 4.0), dpi=150)
categorias = ["Mediana (p50)", "Percentil p(90)", "Percentil p(95)", "Promedio (avg)"]
valores_carga = [7.79, 13.66, 16.95, 9.17]
valores_estres = [338.33, 1410.0, 2010.0, 1760.0]

x = np.arange(len(categorias))
ancho = 0.35

rects1 = ax.bar(x - ancho/2, valores_carga, ancho, label="Prueba de Carga (25 VUs)", color="#2563EB")
rects2 = ax.bar(x + ancho/2, valores_estres, ancho, label="Prueba de Estrés (120 VUs)", color="#DC2626")

ax.set_title("Comparativa de Tiempos de Respuesta: Carga Normal vs. Estrés (ms)", fontsize=11.5, fontweight="bold", color="#1E3A5F", pad=12)
ax.set_ylabel("Milisegundos (ms)", fontsize=9.5)
ax.set_xticks(x)
ax.set_xticklabels(categorias, fontsize=9.5)
ax.grid(True, axis="y", linestyle="--", alpha=0.35)
ax.legend(fontsize=8.5)

for rect in rects1:
    h = rect.get_height()
    ax.annotate(f"{h:.1f} ms", xy=(rect.get_x() + rect.get_width()/2, h), xytext=(0, 3),
                textcoords="offset points", ha="center", va="bottom", fontsize=8, color="#1E3A5F", fontweight="bold")
for rect in rects2:
    h = rect.get_height()
    ax.annotate(f"{h:.1f} ms", xy=(rect.get_x() + rect.get_width()/2, h), xytext=(0, 3),
                textcoords="offset points", ha="center", va="bottom", fontsize=8, color="#991B1B", fontweight="bold")

plt.tight_layout()
plt.savefig("k6_tests/results/grafico_3_comparativa.png")
plt.close()
print("Gráficos generados exitosamente en k6_tests/results/")
