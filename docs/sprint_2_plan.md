# Sprint 2 — Plan: intermediate + marts del embudo

**Objetivo:** implementar la spec 02: dos marts fiables como materia prima del laboratorio de pricing.
**Capacidad:** ~8 h. **Estimación total:** 7,5 h (incluye 1 h de margen).

**Definition of Done (BRIEF §7):** `fct_ad_auctions` y `mart_ad_yield_daily` con tests (incluida la detección de anomalías) y documentación.

## Historias

| # | Historia | Horas | Criterio de aceptación |
|---|---|---|---|
| 2.1 | `int_ad_funnel__bids_by_auction` | 1,0 | 1 fila por subasta con pujas; precios con sufijo `_usd` |
| 2.2 | `fct_ad_auctions` | 1,5 | Filas = requests (3.469.830); partición por `request_date`, cluster por `ad_unit_id` |
| 2.3 | `mart_ad_yield_daily` | 1,0 | 1 fila por ad unit y día; numeradores y denominadores además de ratios |
| 2.4 | YAML, tests estructurales y conciliaciones | 1,0 | `unique`/`not_null` en claves; recuentos y sumas cuadran |
| 2.5 | Tests de plausibilidad P1-P8 | 1,0 | Los 8 tests existen con la severidad de la spec |
| 2.6 | Informe final | 1,0 | P1-P8 (filas que fallan), tipo de subasta, coste |
| — | Margen | 1,0 | — |

**Regla:** si un test falla, no se corrige ni el dato ni el test: se reporta test, nº de filas y 5 ejemplos.
**Examen a ciegas:** no se consulta `generator/` para interpretar los resultados de P1-P8.

## Detalles técnicos que la spec no fija (revisables)
- Intermediate como `view`; `mart_ad_yield_daily` como `table` sin partición (es pequeña).
- Ratios con `safe_divide`: denominador 0 da NULL, no error.
- `second_bid_cpm_usd` es la segunda puja por posición: si las dos mejores empatan, es igual a la máxima.
- Clics e impresiones se asignan al día de la petición (`request_date`).
- En P1-P7, un valor NULL donde debería haber dato cuenta como fallo (la regla no se puede verificar).
- "Posterior" en P5 y P6 es estricto: el mismo instante cuenta como fallo.
- P8 compara con los días disponibles entre los 4 anteriores del mismo día de la semana. Un ad unit sin ninguna petición en un día no tiene fila, así que P8 no lo ve.
- La conciliación de ingresos admite 0,01 USD de diferencia por redondeo de FLOAT64.
- Como un test `error` que falla bloquea los modelos posteriores en `dbt build`, si falla alguno se usan `dbt run` y `dbt test` por separado para tener el informe completo.

---

## Informe (21/12/2026) — pendiente de decisión de Sergi

Historias 2.1-2.6 implementadas. 16 tests: 13 pasan, 2 fallan (P3, P7) y 1 avisa (P8). No se ha corregido nada.
Los modelos se construyeron con `dbt run`: `dbt build` no queda en verde mientras P3 y P7 fallen.

**Estructura:** claves únicas y sin nulos; `fct_ad_auctions` = 3.469.830 filas; impresiones e ingresos concilian.

| ID | Resultado | Filas que fallan |
|---|---|---|
| P1 | Pasa | 0 |
| P2 | Pasa | 0 |
| P3 | **Falla** | 1 puja (56,57 USD, `won`) |
| P4 | Pasa | 0 |
| P5 | Pasa | 0 |
| P6 | Pasa | 0 |
| P7 | **Falla** | 7.410 (0,47% de las impresiones visibles) |
| P8 | **Avisa** | 354 de 672 ad unit × día, todas por encima de la mediana |

**P3:** `bid_p06_20260920_00185708`, floor 1,30; las demás pujas de la subasta están por debajo de 5,50.

**P7:** `in_view_ms` entre 170 y 999, sin nulos ni ceros. Reparto uniforme: los 21 ad units y los 60 días, 0,44-0,51% en los 12 con más casos. Son 7,65 USD de 1.640,94 de ingreso visible.

**P8:** 92 casos son de ad units con mediana < 100 peticiones; 176, de ad units con mediana >= 1.000. El tráfico total sube de ~41 k peticiones/día (segunda semana) a ~73 k (finales de septiembre), y una mediana de las 4 semanas anteriores va siempre por detrás.

**Fuera del alcance de P8:** del 01/08 al 05/08 hay entre 61 k y 90 k peticiones/día, y del 07/08 en adelante unas 40 k, con eCPM también más alto (~1,26 frente a ~1,06). P8 solo mira desde el día 29.

**Tipo de subasta:** clearing = puja ganadora en el 1,65% de las impresiones. En el 100%, clearing = max(floor, segunda puja) + 0,01, con tope en la puja ganadora. Es segundo precio con floor; en el 34,87% manda el floor.

**Coste del sprint:** ~4 GB facturados.
