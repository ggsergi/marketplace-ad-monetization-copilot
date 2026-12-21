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
