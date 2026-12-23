# Spec L02 — Lección 2: curva de demanda y precio mínimo óptimo

> **Estado: APROBADA por Sergi (22/12/2026).** Commit y push solo cuando Sergi apruebe los resultados.

## Objetivo
Construir la curva de demanda y la curva de ingresos por floor con las pujas reales (incluidas las `below_floor`) y medir la elasticidad del fill.

## Entregables
1. `analysis/02_demand_curve.ipynb` (kernel del `.venv`), ejecutado y con salidas guardadas.
2. `docs/memos/02_demand_curve.md` con dos secciones:
   - **Hechos** (Claude Code): cifras y observaciones, sin recomendaciones. Incluye los límites de abajo.
   - **Recomendación** (Sergi): título y hueco vacío.

## Fuera de alcance
- No crear modelos dbt nuevos sin preguntar a Sergi.
- No añadir paquetes fuera de `requirements.txt`.
- First price (lección 3). Experimentos (lección 6-7).

## Datos
- **Pujas por subasta:** `max_bid_cpm_usd` y `second_bid_cpm_usd` de `fct_ad_auctions`. Ya se calculan en `int_ad_funnel__bids_by_auction` con todas las pujas con importe (`won`, `lost`, `below_floor`) y sin las `timeout`, así que no hay que recalcularlas.
- **Periodo:** todo, del 01/08 al 29/09/2026.
- **Base:** sin usuarios intensivos. El total se repite con ellos incluidos, como comparación.
  - Usuario intensivo: 200 peticiones o más en alguno de los bloques fijos de 14 días contados desde el 01/08 (01-14/08, 15-28/08, 29/08-11/09, 12-25/09 y 26-29/09, este último de solo 4 días). Si supera el corte en cualquier bloque, se excluye en todo el periodo.
  - Reportar cuántos usuarios y qué % de peticiones e ingresos se excluyen, comparado con el notebook 01 (372 usuarios en el pico; ~11 % de las peticiones en las ventanas de 14 días).
- **Lectura de `fct_ad_auctions`:** siempre filtrando por `request_date` y solo con las columnas necesarias.

## Simulación (second price, sin el +0,01)
- **Floors:** de 0,10 a 5,00 USD en pasos de 0,05 (99 valores).
- **Precio por subasta:** si no hay pujas o la puja más alta < floor → 0; si no, precio = max(floor, segunda puja). Sin segunda puja, precio = floor.
- **Ingresos simulados (USD)** = Σ precios / 1000 × render rate observado del ad unit.
  - Render rate del ad unit = impresiones / subastas ganadas en la base y el periodo.
  - Supuesto: el render no depende del floor.
- **`match_rate` simulado** = subastas vendidas / total de subastas (incluidas las que no tienen pujas).
- **`fill_rate` simulado** = `match_rate` × render rate del ad unit, comparable con el `fill_rate` del mart.
- **Toda la lógica de simulación va en SQL**, legible y comentado. Python solo para gráficos y tablas.
- La regla de precio se escribe una sola vez, como función temporal de BigQuery (`create temp function simulated_price(max_bid, second_bid, floor)`). V1 y la simulación real usan exactamente esa función.

## Validaciones obligatorias (antes de enseñar ningún resultado)
- **V1. Caso de juguete con la misma función SQL.** 4 subastas (máxima/segunda): 2,00/0,80 · 1,60/1,40 · 1,20/sin segunda · 3,00/1,70. Con floors 1,00 / 1,50 / 1,20 / 1,25 debe dar 5,10 / 4,70 / 5,50 / 4,35 (sin dividir por 1000 ni aplicar render). Si no cuadra, parar y avisar.
- **V2. Back-test.** Con el floor real de cada subasta, comparar los ingresos simulados con `billable_revenue_usd` del mart, en total y por ad unit. Mostrar la diferencia en %. Si en el total es > 5 %, parar y avisar.
  - Diferencia esperada antes de empezar: alrededor de -1 %. La simulación no suma el +0,01 del precio real, que de media es 0,0099 USD sobre un eCPM de unos 1,09.
- **V3.** El `match_rate` y el `fill_rate` simulados no suben nunca al subir el floor, en el total y en cada ad unit.
- **V4.** 5 subastas de ejemplo (una por cada caso: sin pujas, máxima < floor, sin segunda puja, segunda < floor, segunda ≥ floor) con sus pujas, floor real y precio simulado, y el SQL para comprobarlas a mano en BigQuery.

## Resultados
1. **Floor actual:** dentro de cada ad unit, ¿el floor es siempre el mismo o cambia entre subastas? Si cambia, ¿con qué varía? Candidatas: hora (de `requested_at`), día de la semana, fecha, `device_type`, `country`, `page_type`, `layout_version`.
2. **Curvas de ingresos y fill frente al floor:** total y los 5 ad units con más ingresos.
3. **Por ad unit:** floor actual medio, floor óptimo simulado y uplift en % y en USD/mes.
   - El floor óptimo es un floor único por ad unit, el que da más ingresos en la rejilla.
   - El uplift compara la simulación con el floor óptimo frente a la simulación con el floor real de cada subasta, para no mezclar el error del modelo con el efecto del floor.
   - USD/mes = media diaria × 30.
   - Si el resultado 1 muestra que el floor ya varía dentro de un ad unit, comparar también el floor único óptimo con los floors reales (simulados) y señalar los ad units donde el floor único rinde menos.
4. **Elasticidad del `match_rate` y del `fill_rate` en el floor actual,** subiendo y bajando un 10 % el floor real de cada subasta. Elasticidad = (% de cambio de la tasa) / (% de cambio del floor). Se da cada lado por separado, en total y por ad unit.
5. **Precipicios:** floors donde los ingresos caen más de un 5 % en un solo paso de 0,05, en el total y en los 5 ad units principales.

## Límites (el memo debe decirlos)
- En la simulación los compradores no cambian su forma de pujar.
- Es second price; first price se tratará en la lección 3.
- El render rate se supone constante.
- El uplift es un techo (upper bound), porque supone que los compradores no reaccionan al nuevo floor.
- La segunda puja puede ser del mismo DSP que la primera (duplicación, notebook 01). La simulación mantiene la regla observada en el dataset.
- La simulación da la hipótesis; el experimento la confirma.

## Formato
- Cada sección empieza con una celda markdown: pregunta → resultado en una frase.
- Gráficos con título, ejes con unidades y USD donde aplique.
- Las validaciones V1-V4 van al principio del notebook, antes de cualquier resultado.

## Coste
Regla de `CLAUDE.local.md` (hasta 10 GB por ejecución sin preguntar). Se lee `fct_ad_auctions` una vez por consulta; la rejilla de 99 floors se cruza en BigQuery sin leer más datos. Se mide con dry run antes de ejecutar.

## Criterios de aceptación
1. V1-V4 superadas y enseñadas antes que los resultados.
2. El notebook corre de principio a fin sin errores desde el `.venv`.
3. Resultados 1-5 y sección "Hechos" del memo escritos.
4. Commit y push **solo cuando Sergi apruebe los resultados**. Reportar el coste en BigQuery.

## Decisiones de Sergi (22/12/2026)
1. Periodo: todo (01/08-29/09).
2. Usuarios intensivos: bloques fijos de 14 días desde el 01/08, corte de 200 peticiones; quien lo supere en un bloque se excluye en todo el periodo.
3. Se dan las dos tasas: `match_rate` (vendidas / subastas) y `fill_rate` (`match_rate` × render rate).
