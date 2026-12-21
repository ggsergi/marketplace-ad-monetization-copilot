# Spec 02 — Intermediate y marts del embudo publicitario

## Contexto
Sprint 2. Parte de la capa de staging (spec 01), ya validada: grain correcto, sin huérfanos, 22 tests en verde.
Objetivo: dos marts fiables que serán la materia prima del laboratorio de pricing (sprints 3-5).

## Fuera de alcance (NO hacer)
- Destacados (`raw_listing_promotions`): van en el sprint 4.
- Capa semántica, agentes, dashboards.
- Corregir datos que fallen un test: si un test falla, NO lo arregles. Reporta test, nº de filas y 5 ejemplos.

## Decisiones de negocio tomadas
1. **Moneda:** `bid_price_cpm` y `clearing_price_cpm` están en **USD**, igual que el floor.
   Evidencia (21/12/2026): 0 pujas `won` y 0 pujas `lost` por debajo del floor; el 100 % de las `below_floor` por debajo.
   Desde intermediate, todas las columnas de precio llevan sufijo `_usd`.
2. **Ingresos:**
   - `billable_revenue_usd` = `clearing_price_cpm_usd / 1000` si la subasta tiene impresión servida; 0 si no. Único "ingreso" oficial.
   - `won_bid_value_usd` = `winning_bid_cpm_usd / 1000` si hay puja `won`; 0 si no.
   - `unrendered_revenue_loss_usd` = `won_bid_value_usd` de las subastas ganadas SIN impresión. Es una cota superior (usa la puja, no el precio final, que no existe sin impresión). Documentarlo así. La diferencia entre puja ganadora y clearing price es el descuento del segundo precio, no una pérdida.
   - `viewable_revenue_usd` = `billable_revenue_usd` solo si `is_viewable = true`.
3. **Ratios del embudo** (las tres, cada una con su numerador y denominador):
   | Métrica | Fórmula | Qué dice |
   |---|---|---|
   | match_rate | subastas con puja won / peticiones | Demanda |
   | render_rate | impresiones / subastas con puja won | Entrega técnica |
   | fill_rate | impresiones / peticiones | Resultado global (= match × render) |
4. **Otras métricas:** eCPM = billable_revenue / impresiones × 1000; RPM = billable_revenue / peticiones × 1000; bid_density = pujas / subasta; timeout_rate = pujas timeout / pujas; below_floor_rate = pujas below_floor / pujas; viewability_rate = impresiones visibles / impresiones; CTR = clics / impresiones.

## Modelos

**`int_ad_funnel__bids_by_auction`** — One row per auction that received at least one bid.
Agregar las pujas a nivel subasta ANTES de unir: n_bids, n_bidders (dsp_id distintos), n_timeout_bids, n_below_floor_bids, is_outlier_bid (alguna puja > 50 USD), max_bid_cpm_usd y second_bid_cpm_usd (entre pujas no timeout), winning_bid_id, winning_dsp_id, winning_bid_cpm_usd (de la puja `won`), avg_response_ms.

**`fct_ad_auctions`** — One row per auction (= ad request).
- Base: `stg_ad_funnel__requests` (todas las subastas, también las que no tienen pujas).
- LEFT JOIN a `int_ad_funnel__bids_by_auction`, a impresiones (0-1 por subasta) y a clics (0-1 por impresión; grain ya verificado y testeado, no hace falta intermediate).
- Columnas: atributos de la petición, agregados de pujas, campos de la impresión (impression_id, clearing_price_cpm_usd, is_viewable, in_view_ms, impressed_at), flags `has_bid`, `has_won_bid`, `is_rendered`, `is_clicked`, `is_outlier_bid`, y las 4 columnas de ingresos de la decisión 2.
- Materialización `table`, particionada por `request_date`, clusterizada por `ad_unit_id`.

**`mart_ad_yield_daily`** — One row per ad unit and day.
- Columnas de volumen: requests, auctions_with_bids, auctions_won, impressions, viewable_impressions, clicks, bids, timeout_bids, below_floor_bids.
- Ingresos: billable_revenue_usd, won_bid_value_usd, unrendered_revenue_loss_usd, viewable_revenue_usd.
- Ratios de la decisión 3 y 4, más avg_floor_cpm_usd.
- **Guardar siempre numeradores y denominadores**, no solo ratios (los ratios no se pueden promediar entre días).
- Clave `ad_unit_day_key` (ad_unit_id + request_date) para el test de unicidad.

## Tests estructurales
- `fct_ad_auctions.auction_id`: unique, not_null.
- `mart_ad_yield_daily.ad_unit_day_key`: unique, not_null.
- Recuentos: filas de `fct_ad_auctions` = filas de `stg_ad_funnel__requests` (3.469.830).
- Conciliación: suma de impressions del mart = filas de `stg_ad_funnel__impressions`; suma de billable_revenue_usd del mart = suma en `fct_ad_auctions`.

## Tests de plausibilidad de negocio (examen a ciegas)
| ID | Regla | Severidad |
|---|---|---|
| P1 | floor ≤ clearing_price ≤ winning_bid (precio final entre el mínimo y la puja ganadora) | error |
| P2 | pujas `won` y `lost` ≥ floor; pujas `below_floor` < floor | error |
| P3 | floor y precio final entre 0,01 y 50 USD | error |
| P3 (pujas) | pujas entre 0,01 y 50 USD; las que pasan de 50 se marcan con `is_outlier_bid`, no se borran | warn |
| P4 | floor > 0 (no hay house ads ni backfill en el dataset; si existieran, serían la excepción documentada) | error |
| P5 | impresión posterior a la petición y como máximo 60 min después (si no, evento tardío) | warn |
| P6 | clic posterior a la impresión | error |
| P7 | en ningún día más del 1 % de las impresiones con `is_viewable = true` tiene `in_view_ms` < 1000 | warn |
| P8 | peticiones diarias por ad unit a menos de ±40 % de la mediana de los 7 días anteriores (solo si esa mediana es ≥ 500 peticiones, desde el día 8 de datos) | warn |

**Discrepancia conocida (P7):** ~0,5 % de las impresiones visibles tiene `in_view_ms` < 1000. Manda `is_viewable`, que es lo que paga el comprador; no se crean métricas alternativas de visibilidad.

## Comprobación a reportar (no decidir)
- Tipo de subasta: % de impresiones con clearing_price = winning_bid. Si ~100 % → primer precio; si clearing ≈ segunda puja → segundo precio.

## Criterios de aceptación
1. `dbt build` de intermediate y marts sin errores (los warn se reportan).
2. Recuentos y conciliaciones cuadran.
3. Informe final: resultado de cada test P1-P8 (filas que fallan), tipo de subasta, coste en BigQuery.
4. Cada modelo con `description` en inglés que empieza por su grain.
