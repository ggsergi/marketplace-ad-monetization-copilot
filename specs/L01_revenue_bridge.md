# Spec L01 — Lección 1: Descomposición de ingresos (revenue bridge)

## Objetivo
Explicar los movimientos de ingresos del periodo 01/08–29/09/2026 separando las palancas: volumen, match rate, render rate, eCPM, y efecto precio frente a efecto mezcla. Diagnosticar las 4 pistas del sprint 2.

## Entregables
1. Notebook `analysis/01_revenue_bridge.ipynb` (Python, kernel del `.venv`), ejecutado y con salidas guardadas.
2. `docs/memos/01_revenue_bridge.md` con DOS secciones:
   - **Hechos** (la escribe Claude Code): cifras y observaciones, sin recomendaciones.
   - **Recomendación** (la escribe Sergi): dejar el título y un hueco vacío.

## Fuera de alcance
- No excluir ni corregir datos. No hacer recomendaciones de negocio.
- No añadir paquetes fuera de `requirements.txt`.

## Definiciones (las de la spec 02)
- Revenue = requests × fill_rate × eCPM / 1000. fill_rate = match_rate × render_rate. RPM = fill_rate × eCPM.
- Las ratios de un periodo se calculan desde sumas de numeradores y denominadores, nunca promediando ratios diarios.
- Comparación entre periodos de distinta longitud: usar medias diarias de volumen e ingresos.

## Hipótesis de Sergi (el notebook las confirma o las tumba, sin forzar)
- **H1 (pico 1-5 ago):** es un efecto volumen (evento, marketing o error), no tráfico malo, porque el eCPM también sube.
- **H2 (crecimiento 41k → 73k):** si es tráfico de mala calidad, bajarán la demanda por petición (match rate, pujas por subasta) y el RPM.
- **H3 (au_053/au_054, 12-15 sep):** subidas de peticiones; hay que ver si los ingresos acompañan.
- **H4 (11 posición-días sin peticiones):** problema técnico; cuantificar el ingreso perdido.

## Análisis

**A. Visión general diaria.** Gráficos diarios de: requests, match_rate, render_rate, fill_rate, eCPM, RPM y billable_revenue_usd. Marcar con sombreado el 01-05/08 y el 12-15/09.

**B. Bridge del pico de agosto.** Periodo A = 01-05/08, periodo B = 08-14/08 (medias diarias).
- Efecto volumen = (Req_B − Req_A) × Fill_A × eCPM_A / 1000
- Efecto fill = Req_B × (Fill_B − Fill_A) × eCPM_A / 1000
- Efecto precio = Req_B × Fill_B × (eCPM_B − eCPM_A) / 1000
- Comprobar que la suma = ΔRevenue. Gráfico de cascada (barras con matplotlib).

**C. Efecto precio frente a efecto mezcla** (para el cambio de eCPM de B, y luego de E), por ad_unit, con s = cuota de impresiones y e = eCPM:
- Efecto tasa = Σ s_A,i × (e_B,i − e_A,i)
- Efecto mezcla = Σ (s_B,i − s_A,i) × e_B,i
- Comprobar que suman ΔeCPM. Tabla de las 5 ad units que más aportan a cada efecto.

**D. ¿De dónde viene el volumen?** Para el pico de agosto y para el crecimiento: reparto de requests por ad_unit, device_type, country y page_type (desde `fct_ad_auctions`, filtrando por partición `request_date`). Tabla de las dimensiones que más cambian de cuota.

**E. Crecimiento de tráfico.** Periodo A = 08-21/08, periodo B = 16-29/09.
- Bridge como en B, y mezcla como en C.
- Calidad del tráfico por segmento nuevo frente a antiguo: match_rate, pujas por subasta (bid density), viewability_rate, CTR, eCPM.

**F. au_053 y au_054 (12-15/09).** Diario de requests, match_rate, eCPM y RPM de esas dos ad units del 01/09 al 29/09; cambios de layout_version, page_type o slot en esas fechas.

**G. Posición-días sin peticiones.** Listar los 11 (ad_unit, día). Para cada uno: requests medios de esa ad unit los 7 días anteriores y RPM medio. Ingreso perdido estimado = requests esperados × RPM / 1000. Total en USD.

## Formato
- Cada sección empieza con una celda markdown: pregunta → resultado en una frase.
- Gráficos legibles: título, ejes con unidades, USD donde aplique.
- Al final del notebook: tabla resumen H1-H4 con columnas Hipótesis, Veredicto (confirmada / tumbada / parcial), Evidencia (una línea).

## Coste
Leer de los marts. Si hay que leer `fct_ad_auctions`, filtrar siempre por `request_date` y seleccionar solo las columnas necesarias. Regla de los 10 GB.

## Criterios de aceptación
1. El notebook corre de principio a fin sin errores desde el `.venv`.
2. Los bridges suman exactamente la diferencia de ingresos (y la mezcla, la de eCPM).
3. Tabla H1-H4 completa y sección "Hechos" del memo escrita.
4. Commit y push. Reportar coste en BigQuery.
