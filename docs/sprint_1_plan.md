# Sprint 1 — Plan: repo + staging del embudo

**Objetivo:** implementar la spec 01 (staging de requests, bids, impressions, clicks) con el grain protegido por tests.
**Capacidad:** ~8 h. **Estimación total:** 7,5 h (incluye 1 h de margen).

**Definition of Done (BRIEF §7):** spec 01 implementada; tests pasando; `dbt source freshness` en WARN (esperado).

---

## Historias

| # | Historia | Horas | Commit |
|---|---|---|---|
| 1.1 | Esqueleto del proyecto dbt y conexión a BigQuery | 1,0 | `chore: dbt project scaffold` |
| 1.2 | Sources y freshness del embudo | 0,75 | `feat: ad funnel sources` |
| 1.3 | 4 modelos de staging | 1,5 | `feat: ad funnel staging models` |
| 1.4 | YAML de modelos + tests genéricos | 1,0 | `test: ad funnel generic tests` |
| 1.5 | Tests singulares de negocio | 0,5 | `test: ad funnel singular tests` |
| 1.6 | Build, validación y reporte | 1,0 | — (solo reporte) |
| 1.7 | README mínimo | 0,75 | `docs: minimal README` |
| — | Margen (imprevistos, revisión) | 1,0 | — |

### 1.1 Esqueleto del proyecto dbt
Crear `dbt_project.yml` (staging materializado como `view`) y comprobar la conexión. `profiles.yml` vive fuera del repo (`~/.dbt/`).
**Aceptación:**
- `dbt debug` OK.
- `profiles.yml` y claves fuera del repo; `git status` no muestra secretos.
- Sin paquetes añadidos (no hay `packages.yml`).

### 1.2 Sources y freshness
`models/staging/ad_funnel/_ad_funnel__sources.yml` con source `raw` → `adtech-auction-analytics.raw_product_analytics`, 4 tablas, `loaded_at_field: loaded_at`, `warn_after: 24 hours`.
**Aceptación:**
- `dbt source freshness` devuelve WARN en las 4 tablas, ningún ERROR.

### 1.3 Modelos de staging
`stg_ad_funnel__requests|bids|impressions|clicks.sql` con estructura `source → renamed`, columnas agrupadas con comentarios (claves / atributos / medidas / tiempo) y renombres de la spec (`*_ts → *_at`, `dt → *_date`, `loaded_at → _loaded_at`).
**Aceptación:**
- Mismas columnas que la spec, ni una más ni una menos.
- Sin joins, filtros ni cálculos. Precios con su nombre original (`bid_price_cpm`, `clearing_price_cpm`, `floor_cpm_usd`).

### 1.4 YAML de modelos + tests genéricos
`_ad_funnel__models.yml`: `description` de cada modelo en inglés, empieza por "One row per ..."; tests de la tabla de la spec 01.
**Aceptación:**
- Todos los tests de la tabla de la spec presentes.
- `dbt parse` sin errores.

### 1.5 Tests singulares
`tests/assert_max_one_won_bid_per_auction.sql` (severidad error) y `tests/assert_impression_bid_is_won.sql` (severidad warn).
**Aceptación:**
- Cada test devuelve las filas que violan la regla (0 filas = pasa).
- Severidades configuradas como en la spec.

### 1.6 Build, validación y reporte
**Aceptación (criterios 1–4 de la spec):**
- `dbt build --select staging.ad_funnel` sin errores.
- Recuento de filas staging = raw en los 4 modelos.
- Reporte con resultado de cada test y recuento por modelo.
- Antes de ejecutar: aviso de bytes estimados (ver "Coste").

### 1.7 README mínimo
Qué es el proyecto, la pregunta de negocio, el stack y el estado ("work in progress: sprint 1").
**Aceptación:**
- En inglés, máximo 15 líneas, sin rutas personales.

---

## Coste en BigQuery
Staging son vistas: crearlas no escanea datos. El coste está en los tests (`unique`, `relationships`) y los recuentos. Medido con dry run: los 20 tests genéricos escanean ~1,84 GB por ejecución (~0,2% de la cuota gratuita de 1 TB/mes).

## Riesgos
- Tipos de las columnas raw distintos a lo esperado (p. ej. `dt` como STRING) → habría que castear; lo confirmo contigo antes.
- Test `relationships` en tablas de millones de filas: lento pero barato; lo vigilo.

## Fuera del sprint
Intermediate y marts (sprint 2), staging de destacados (sprint 4) y las preguntas abiertas de la spec 01 (moneda de precios, subastas sin pujas).

---

## Estado: sprint 1 CERRADO (21/12/2026)

| # | Historia | Estado | Commit |
|---|---|---|---|
| 1.1 | Esqueleto dbt + conexión | Hecha (`dbt debug` OK) | 97f57d8 |
| 1.2 | Sources + freshness | Hecha (WARN en las 4 tablas) | 6a2eb9f |
| 1.3 | 4 modelos de staging | Hecha (4 vistas en `dbt_sergi_staging`) | b2ea2a1 |
| 1.4 | YAML de modelos + tests genéricos | Hecha (20 de 20 tests pasan) | `test: ad funnel generic tests` |
| 1.5 | Tests singulares | Hecha (2 de 2 pasan; ~0,88 GB) | `test: ad funnel singular tests` |
| 1.6 | Build, validación y reporte | Hecha (4 modelos y 22 tests en verde) | `docs: close sprint 1` |
| 1.7 | README mínimo | Hecha | `docs: minimal README` |

**Decisiones tomadas durante el sprint**
- Motor: dbt Fusion 2.0 (local, sin dbt platform). MetricFlow queda como opcional en el sprint 6; el .venv con Python 3.12 será para los análisis de pricing.
- Datasets: base `dbt_sergi` (EU), uno por capa vía `+schema` → `dbt_sergi_staging`, `dbt_sergi_intermediate`, `dbt_sergi_marts`.
- Auth: oauth (`gcloud auth application-default login`). Profile en `~/.dbt/profiles.yml`.
- Tipos raw ya correctos (comprobado en `INFORMATION_SCHEMA`): sin casts en staging.
- Spec 01: añadidos `not_null` en `impressions.auction_id`, `impressions.bid_id`, `clicks.impression_id`. `accepted_values` de `bid_status` con severidad error.
- Recuento staging = raw (criterio 3): consulta manual reportada, sin test nuevo.
- `loaded_at` cubre del 02/08 al 30/09/2026 (carga diaria simulada); el WARN de freshness es el esperado.

**Pregunta resuelta**
- Idioma de las `description`: en inglés, empezando por "One row per ...". Spec 01 actualizada.

## Validación final (criterios de la spec 01)

1. `dbt build --select staging.ad_funnel`: 4 modelos y 22 tests (20 genéricos + 2 singulares), todo en verde.
2. `dbt source freshness`: WARN en las 4 tablas, ningún ERROR (esperado).
3. Filas staging = raw:

| Modelo | Raw | Staging |
|---|---|---|
| requests | 3.469.830 | 3.469.830 |
| bids | 9.480.393 | 9.480.393 |
| impressions | 2.761.078 | 2.761.078 |
| clicks | 2.993 | 2.993 |

## Retro

**Qué salió bien**
- El grain estaba verificado en la spec antes de escribir código: los 22 tests pasaron a la primera.
- Preguntar antes de construir evitó rehacer: tipos raw (sin casts), región EU, `not_null` que faltaban.
- Commits pequeños, uno por historia.

**Qué ajustamos**
- Motor: dbt Fusion en vez de dbt Core.
- BRIEF v4: el foco pasa de copiloto con IA a laboratorio de pricing.
- Spec 01: fechas reales de `loaded_at`, 3 `not_null` más y descripciones en inglés.
- Coste de los tests: la estimación a ojo (< 1 GB) se quedó corta (1,84 GB los genéricos). Ahora se mide con dry run.
- Regla nueva: por debajo de 5 GB se ejecuta sin preguntar y se reporta después.

**Coste total en BigQuery** (GB facturados, `INFORMATION_SCHEMA.JOBS_BY_USER`, del 17 al 21/12/2026)
- ~5,5 GB, ~0,5% de la cuota gratuita de 1 TB/mes: ~4,8 GB del sprint y ~0,7 GB de la verificación previa del grain.
- Un `dbt build` completo del staging: ~2,7 GB.

**Siguiente:** sprint 2, cuando Sergi escriba la spec 02.
