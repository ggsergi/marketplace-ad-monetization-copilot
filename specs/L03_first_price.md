# Spec L03 — Lección 3: floor óptimo en first price con bid shading

> **Estado: APROBADA por Sergi (23/12/2026).** Commit y push solo cuando Sergi apruebe los resultados.

## Objetivo
Simular el floor óptimo en first price con distintos niveles de bid shading y compararlo con second price (lección 2).

## Entregables
1. `analysis/03_first_price.ipynb` (kernel del `.venv`), ejecutado y con salidas guardadas.
2. `docs/memos/03_first_price.md` con dos secciones:
   - **Hechos** (Claude Code): cifras y observaciones, sin recomendaciones. Incluye los límites de abajo.
   - **Recomendación** (Sergi): título y hueco vacío.
3. Al final del notebook y del informe a Sergi: "Lo importante en 3 frases", en lenguaje sencillo y sin nombres de tablas.

## Fuera de alcance
- No crear modelos dbt nuevos ni añadir paquetes fuera de `requirements.txt`.
- Estimar s con datos (no hay logs de first price en el dataset).
- Segmentación (lección 4) y experimentos (lecciones 6-7).

## Supuestos
- **Las pujas del dataset son la valoración real del comprador.** Se generaron en second price, donde pujar tu valor es lo racional.
- **Base** = max(floor, segunda puja). Sin segunda puja, base = floor.
- **Precio first price** = base + (1 − s) × (puja máxima − base), si la puja máxima ≥ floor; si no, 0.
  - s = eficiencia del shading: con s = 1 el comprador paga solo la base (igual que second price sin el +0,01); con s = 0 pagaría su puja entera.
- **Escenarios:** s = 1 (shading perfecto, = second price), s = 0,8 y s = 0,5.
- **Todo lo demás, igual que L02:**
  - Base de usuarios: sin los 914 intensivos, con el mismo criterio de bloques de 14 días.
  - Periodo: 01/08 a 29/09/2026.
  - Rejilla: floors de 0,10 a 5,00 USD en pasos de 0,05.
  - Render rate observado por ad unit.
  - Ingresos simulados = Σ precios / 1000 × render rate. USD/mes = media diaria × 30.
- **La regla va en una función temporal de SQL** (`first_price(max_bid, second_bid, floor, s)`), escrita una sola vez y usada por V1, V2 y la simulación. Python solo para gráficos y tablas.

## Validaciones (antes de enseñar ningún resultado)
- **V1. Caso de juguete con la misma función SQL:**
  - Puja máxima 2,00, segunda 1,30, floor 1,00 → s = 1: 1,30 · s = 0,8: 1,44 · s = 0,5: 1,65.
  - Sin segunda puja (máxima 2,00, floor 1,00, s = 0,5) → 1,50.
  - Puja máxima 0,90 con floor 1,00 → 0.
  - Si no cuadra, parar y avisar.
- **V2. Con s = 1 coincide con L02,** de dos formas:
  - En la misma consulta, la función nueva con s = 1 y la función `simulated_price` de L02 deben dar el mismo precio en todas las subastas y floors (diferencia 0).
  - Ingresos por ad unit con los floors actuales (37,95 USD/día en total), floor óptimo por ad unit y total con el óptimo (38,18 USD/día) deben coincidir con el notebook 02.
  - Si no, parar y avisar.

## Resultados
1. **Por escenario:** floor óptimo por ad unit, ingresos y uplift frente a los floors actuales. El uplift compara simulación con simulación, con el mismo s en los dos lados.
2. **¿Cambia el floor óptimo con s?** En qué dirección y en qué ad units.
3. **Curva de ingresos frente al floor para el total** (mismo floor para todo el inventario, como en L02), con las tres curvas en el mismo gráfico y una nota: la diferencia de nivel entre curvas la produce el supuesto de s, no los datos.

## Límites (el memo debe decirlos)
- s es un supuesto, no un dato: en la realidad se estima con experimentos o con los logs de pujas.
- Se supone el mismo s para todos los DSP y ad units.
- Los compradores no cambian su valoración al cambiar el floor.
- La diferencia de nivel de ingresos entre escenarios la produce el supuesto de s, no los datos: con valoraciones fijas, un s menor siempre cobra más. Lo comparable es el floor óptimo y el uplift dentro de cada escenario.

## Formato
- Cada sección empieza con una celda markdown: pregunta → resultado en una frase.
- Gráficos con título, ejes con unidades y USD donde aplique.
- V1 y V2 al principio del notebook.

## Coste
Regla de `CLAUDE.local.md` (hasta 10 GB por ejecución sin preguntar). Dry run antes de cada consulta. Se espera alrededor de 1 GB por ejecución completa, como en L02.

## Criterios de aceptación
1. V1 y V2 superadas y enseñadas antes que los resultados.
2. El notebook corre de principio a fin sin errores desde el `.venv`.
3. Resultados 1-3, sección "Hechos" del memo y "Lo importante en 3 frases" escritos.
4. Commit y push solo cuando Sergi apruebe los resultados. Reportar el coste en BigQuery.

## Decisiones de Sergi (23/12/2026)
1. El resultado se centra en el floor óptimo y el uplift dentro de cada escenario. Los ingresos de los tres escenarios van juntos, con una nota que explique que la diferencia de nivel la produce el supuesto de s. También va en los límites del memo.
2. No se repite con los usuarios intensivos incluidos.
