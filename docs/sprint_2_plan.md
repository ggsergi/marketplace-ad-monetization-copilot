# Sprint 2 — Plan: intermediate + marts del embudo

**Estado: CERRADO (21/12/2026).** Resultado final y retro al final del documento.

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
- P8 empieza el día 8 de datos y usa los días disponibles entre los 7 anteriores. No ve los días sin ninguna petición (no tienen fila).
- La conciliación de ingresos admite 0,01 USD de diferencia por redondeo de FLOAT64.
- Como un test `error` que falla bloquea los modelos posteriores en `dbt build`, si falla alguno se usan `dbt run` y `dbt test` por separado para tener el informe completo.

---

## Informe inicial (21/12/2026) — con las reglas originales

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

**Coste hasta el informe:** ver la cifra corregida al final (la inicial, ~4 GB, no incluía las consultas de diagnóstico).

## Decisiones de Sergi (21/12/2026)

1. **P3:** 0,01-50 USD sigue en error para floor y precio final; para las pujas pasa a warn. Nuevo flag `is_outlier_bid` en int y fct (a nivel subasta: alguna puja > 50 USD). No se borra ninguna fila.
2. **P7:** manda `is_viewable`, que es lo que paga el comprador. Pasa a warn y solo salta si en un día más del 1% de las visibles tiene `in_view_ms` < 1000. Sin métricas alternativas de visibilidad; discrepancia conocida (~0,5%).
3. **P8:** mediana de los 7 días anteriores, avisa desde ±40%. El mínimo de 500 peticiones se aplica a la mediana, no al día, para ver los desplomes.
4. **Pico de agosto y crecimiento del tráfico:** no se excluye nada. Lo diagnostica Sergi en la lección 1.
5. **`unrendered_revenue_loss`:** vale la definición de la spec 02 (solo subastas ganadas sin impresión). BRIEF y spec 01 actualizados. La diferencia entre puja ganadora y clearing price es el descuento del segundo precio, no una pérdida.
6. **Fechas:** eventos del 01/08 al 29/09/2026; cargas del 02/08 al 30/09 (D+1). Corregido en la spec 01 y en el YAML de sources.

## Resultado con las reglas nuevas

| Test | Resultado | Filas |
|---|---|---|
| P3 floor y precio final (error) | Pasa | 0 |
| P3 pujas (warn) | Avisa | 1 (la puja de 56,57 USD; 1 subasta con `is_outlier_bid`) |
| P7 (warn) | Pasa | 0 (el peor día llega al 0,58%) |
| P8 (warn) | Avisa | 14 de 694 ad unit-días |

**P8:** 7 avisos del 08 al 15/08 son caídas (la mediana aún incluye el pico de agosto) y 7 del 12 al 15/09 son subidas de `au_053` y `au_054` (+48% a +74%).

## Validación final

- `dbt build` completo: 7 modelos y 39 tests, 0 errores y 2 warn aceptados (P3 pujas y P8).
- `fct_ad_auctions` = 3.469.830 filas; impresiones e ingresos concilian.
- Tipo de subasta: segundo precio con floor (+0,01).

## Retro

**Qué salió bien**
- Los tests de plausibilidad encontraron cosas reales sin mirar el generador: 1 puja anómala, la discrepancia de visibilidad y los cambios de tráfico.
- Reportar en vez de corregir dejó las decisiones de negocio en manos de Sergi.
- Los dos marts conciliaron a la primera.

**Qué ajustamos**
- P8 pasó de 354 avisos a 14: la regla original comparaba con 4 semanas atrás en un tráfico que crece.
- P3 y P7 distinguen ahora error de dato y rareza aceptable.
- `unrendered_revenue_loss` tenía dos definiciones (2.514 USD frente a 292 USD). Queda una.
- El coste reportado no incluía consultas lanzadas desde otro proyecto de `gcloud`. Corregido.
- La regla de coste sube a 10 GB por ejecución.

**Coste total en BigQuery:** ~14,5 GB facturados (~1,4% de la cuota gratuita mensual de 1 TB), 3,1 GB de ellos en el proyecto por defecto de `gcloud`. Un `dbt build` completo: ~7,6 GB.

## Limitación conocida

- **Días con cero peticiones:** un ad unit sin peticiones en un día no genera fila en `mart_ad_yield_daily` (faltan 11 combinaciones de ad unit y día), así que P8 no lo detecta y las medias por día lo ignoran. Se resolvería con un date spine. No implementado.

## Pistas para la lección 1 (sin diagnosticar)

- **Pico del 1 al 5 de agosto:** entre 61 k y 90 k peticiones diarias frente a unas 40 k desde el día 7, con eCPM también más alto (~1,26 frente a ~1,06).
- **Crecimiento del tráfico:** de ~41 k peticiones diarias (segunda semana de agosto) a ~73 k (finales de septiembre).
- **`au_053` y `au_054`, del 12 al 15 de septiembre:** entre +48% y +74% sobre su mediana de 7 días (`au_054` desde el 12, `au_053` desde el 13).

**Siguiente:** sprint 3, lección 1 (puente de ingresos), cuando Sergi escriba la spec.
