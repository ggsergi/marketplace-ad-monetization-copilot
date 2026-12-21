# Spec 01 — Capa de staging del embudo publicitario

## Contexto
Proyecto dbt (dbt Core + BigQuery) para analizar la monetización publicitaria de un marketplace de coches.
Fuente: `adtech-auction-analytics.raw_product_analytics`.
Esta spec cubre SOLO la capa de staging del embudo: petición → puja → impresión → clic.

## Objetivo
Crear 4 modelos de staging limpios, uno por tabla raw, con el grain verificado y protegido por tests.

## Fuera de alcance (NO hacer)
- Joins entre tablas, agregaciones o lógica de negocio (va en intermediate/marts, spec 02).
- Conversión de monedas o cálculo de métricas (ingresos, eCPM, fill rate).
- Cambiar los nombres de las columnas de precio para ocultar su moneda.
- Inventar reglas no escritas aquí: si algo no está claro, para y pregunta.

## Grain verificado (comprobado con SQL el 17/12/2026)
| Tabla raw | Grain | Filas por subasta | Evidencia |
|---|---|---|---|
| raw_ad_requests | 1 fila por subasta | exactamente 1 | auction_id único (3.469.830) |
| raw_ad_bids | 1 fila por puja | 0 a 13 (mediana 3) | bid_id único; 202.600 subastas sin pujas |
| raw_ad_impressions | 1 fila por impresión | 0 o 1 | impression_id único; ninguna subasta con >1 impresión |
| raw_ad_clicks | 1 fila por clic | 0 o 1 por impresión | click_id único; máx. 1 clic por impresión |

Valores de `bid_status`: won (2.919.761), lost (3.431.363), below_floor (2.577.773), timeout (551.496).

## Convenciones
- Estructura: `with source as (...), renamed as (...) select * from renamed`.
- Timestamps con sufijo `_at`; fechas con sufijo `_date`; booleanos con `is_`.
- Conservar la moneda en el nombre cuando se conoce (`floor_cpm_usd`).
- Conservar `loaded_at` como `_loaded_at` (para frescura y depuración).
- Materialización: `view` para todo staging (configurar en `dbt_project.yml`).
- Agrupar columnas con comentarios: claves / atributos / medidas / tiempo.

## Ficheros a crear
```
models/staging/ad_funnel/
  _ad_funnel__sources.yml
  _ad_funnel__models.yml
  stg_ad_funnel__requests.sql
  stg_ad_funnel__bids.sql
  stg_ad_funnel__impressions.sql
  stg_ad_funnel__clicks.sql
tests/
  assert_max_one_won_bid_per_auction.sql
  assert_impression_bid_is_won.sql
```

## Fuentes
- Source `raw` → database `adtech-auction-analytics`, schema `raw_product_analytics`.
- Tablas: raw_ad_requests, raw_ad_bids, raw_ad_impressions, raw_ad_clicks.
- Frescura: `loaded_at_field: loaded_at`, `warn_after: 24 hours`. Se espera WARN: los eventos van del 01/08 al 29/09/2026 y las cargas (`loaded_at`) del 02/08 al 30/09/2026 (D+1). Es correcto.

## Modelos y columnas
**stg_ad_funnel__requests** — 1 fila por subasta
auction_id, publisher_id, ad_unit_id, page_view_id, anonymous_id, ad_size, slot_name, slot_position, is_above_fold, layout_version, page_type, device_type, country, floor_cpm_usd, request_ts → requested_at, dt → request_date, loaded_at → _loaded_at

**stg_ad_funnel__bids** — 1 fila por puja
bid_id, auction_id, ssp_id, dsp_id, campaign_id, bid_status, bid_price_cpm, response_ms, bid_ts → bid_at, dt → bid_date, loaded_at → _loaded_at

**stg_ad_funnel__impressions** — 1 fila por impresión
impression_id, auction_id, bid_id, publisher_id, ad_unit_id, ssp_id, dsp_id, campaign_id, clearing_price_cpm, is_viewable, in_view_ms, impression_ts → impressed_at, dt → impression_date, loaded_at → _loaded_at

**stg_ad_funnel__clicks** — 1 fila por clic
click_id, impression_id, auction_id, ad_unit_id, campaign_id, click_ts → clicked_at, dt → click_date, loaded_at → _loaded_at

## Tests
| Modelo | Columna | Tests |
|---|---|---|
| requests | auction_id | unique, not_null |
| requests | requested_at | not_null |
| bids | bid_id | unique, not_null |
| bids | auction_id | not_null, relationships → requests.auction_id |
| bids | bid_status | accepted_values [won, lost, below_floor, timeout] |
| impressions | impression_id | unique, not_null |
| impressions | auction_id | unique (máx. 1 impresión por subasta), not_null, relationships → requests |
| impressions | bid_id | not_null, relationships → bids.bid_id |
| clicks | click_id | unique, not_null |
| clicks | impression_id | unique (máx. 1 clic por impresión), not_null, relationships → impressions |

Tests singulares:
- `assert_max_one_won_bid_per_auction`: devuelve las subastas con más de 1 puja `won`. Severidad: error.
- `assert_impression_bid_is_won`: devuelve impresiones cuyo `bid_id` no tiene estado `won`. Severidad: warn.

Cada modelo lleva en el YAML una `description` en inglés que empieza por su grain: "One row per ..." (p. ej. "One row per auction.").

## Criterios de aceptación
1. `dbt build --select staging.ad_funnel` termina sin errores.
2. `dbt source freshness` da WARN (esperado), no ERROR.
3. Recuento de filas igual al raw en los 4 modelos (staging no filtra).
4. Al terminar, reportar: resultado de cada test y recuento de filas por modelo.

## Decisiones tomadas (se aplican en la spec 02, NO en staging)
Staging no calcula ni filtra nada de esto; se documenta aquí para que los nombres y tipos de staging lo soporten.
- **`billable_revenue`** = `clearing_price_cpm / 1000` si la subasta tiene impresión servida; **0** si no. Es el único "ingreso" oficial.
- **`won_bid_value`** = `bid_price_cpm / 1000` de la puja `won`, aunque no haya impresión. Valor ganado, no cobrado.
- **`unrendered_revenue_loss`** = `won_bid_value` solo de las subastas ganadas SIN impresión (definición de la spec 02). La diferencia entre puja ganadora y clearing price es el descuento del segundo precio, no una pérdida.
- Las ~158.700 pujas ganadas sin impresión (~5,4%) son una discrepancia a vigilar (métrica de salud), no ingreso.
- Servida ≠ visible: `viewable_revenue` (solo `is_viewable = true`) se modela aparte si se necesita; no sustituye a `billable_revenue`.

## Preguntas abiertas (NO resolver en esta spec; las decide Sergi)
1. Moneda de `bid_price_cpm` y `clearing_price_cpm`: **resuelta**, están en USD (spec 02, decisión 1).
2. 202.600 subastas sin ninguna puja (~5,8%): cuentan en el denominador del fill rate como "sin demanda". Se analizará en un caso de estudio aparte.
