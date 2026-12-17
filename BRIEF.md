# Brief para Claude Code: Marketplace Ad Monetization Copilot (dbt + BigQuery + IA supervisada) — v3

> Guarda este fichero como `BRIEF.md` en la raíz del repo y léelo antes de cada tarea.
> Responde siempre en español. Escribe código, nombres de modelos, YAML y README en inglés.
> Las specs de cada tarea viven en `specs/` (empieza por `specs/01_staging_ad_funnel.md`).

Working agreements are in CLAUDE.local.md (not versioned)

## 1. Visión

**Producto:** un copiloto de monetización para un marketplace de coches. Un agente de IA responde preguntas de negocio y propone acciones de yield, pero **solo a través de métricas gobernadas** (capa semántica), **dentro de límites** (guardrails) y **con aprobación humana** antes de actuar.

**Pregunta de negocio:** ¿dónde se pierde ingreso publicitario en el marketplace y qué palancas de yield lo recuperan sin dañar la experiencia del usuario?

**Qué demuestra:** modelado dbt (staging → intermediate → marts), capa semántica, calidad y gobernanza del dato, supervisión de agentes de IA, experimentación y criterio de negocio en monetización.

**Dos fuentes de ingreso del marketplace:**
1. Publicidad programática (embudo petición → puja → impresión → clic).
2. Destacados pagados por vendedores (`raw_listing_promotions`).

**Fuera de alcance:** machine learning, tiempo real, datos reales, lado comprador (DSP) más allá de lo necesario para explicar la subasta.

## 2. Datos (ya existen; NO generar datos nuevos)

Proyecto GCP `adtech-auction-analytics`, dataset `raw_product_analytics`. Grain y claves verificados (ver spec 01).

| Tabla | Grain | Filas aprox. |
|---|---|---|
| raw_ad_requests | 1 por subasta | 3,47 M |
| raw_ad_bids | 1 por puja (0–13 por subasta) | 9,48 M |
| raw_ad_impressions | 1 por impresión (0–1 por subasta) | 2,76 M |
| raw_ad_clicks | 1 por clic (0–1 por impresión) | 3 k |
| raw_ad_units, raw_publishers, raw_ad_campaigns | dimensiones | pequeñas |
| raw_listing_promotions | 1 por destacado pagado | 35 k |
| raw_listings, raw_sellers, raw_users, raw_vehicle_models, raw_locations | dimensiones del marketplace | — |
| raw_events | 1 por evento de producto | 6 M |
| raw_experiments, raw_experiment_assignments | experimentos A/B | 7 / 215 k |

**Hechos conocidos del dataset:** 202.600 subastas sin pujas (~5,8%); ~158.700 pujas ganadas sin impresión (~5,4%); 2,58 M de pujas por debajo del floor; 551 k pujas en timeout. El floor está en USD (`floor_cpm_usd`); la moneda de los demás precios está pendiente de confirmar.

## 3. Decisiones de negocio ya tomadas

- **`billable_revenue`** = `clearing_price_cpm / 1000` si hay impresión servida; 0 si no. Es el único "ingreso" oficial.
- **`won_bid_value`** = valor de la puja ganada aunque no se sirva. **`unrendered_revenue_loss`** = `won_bid_value − billable_revenue`.
- Servida ≠ visible: `viewable_revenue` se modela aparte.
- La moneda va siempre en el nombre de la columna cuando se conoce.
- En la capa semántica solo `billable_revenue` se expone como "revenue", para que ni personas ni agentes sumen la métrica equivocada.

## 4. Arquitectura

```
raw (BigQuery) → staging → intermediate → marts → semantic layer (MetricFlow) → agente (MCP) → guardrails + aprobación humana
```

- **Motor:** dbt Fusion engine (local, sin dbt platform) + MetricFlow local en .venv Python 3.12. Fusion construye modelos y tests; MetricFlow se instala aparte en el sprint 3 (no soporta Python 3.14).
- **Staging:** 1 modelo por tabla raw, mismo grain, solo renombrar/tipar. Materialización `view`.
- **Intermediate:** agregar ANTES de unir (p. ej. pujas → subasta, clics → impresión). Nunca unir tablas con grains distintos sin agregar.
- **Marts (borrador, se concreta en specs):**
  - `fct_ad_auctions` — 1 fila por subasta con todo el embudo. Test `unique` en `auction_id`.
  - `mart_ad_yield_daily` — ad unit × día: requests, fill rate, impresiones, billable_revenue, eCPM, RPM, floor medio, bid density, viewability, timeout rate, unrendered rate.
  - `mart_floor_analysis` — distribución de pujas por tramo de precio frente al floor (simulación tipo bid landscape).
  - `mart_listing_promotions_daily` — ingresos de destacados por producto y día.
- **Capa semántica:** métricas definidas en MetricFlow + `docs/metrics.md` (definición, numerador, denominador, exclusiones, owner).
- **Agente copiloto (interno):** consulta solo métricas de la capa semántica, nunca SQL libre sobre tablas. Integración con un **servidor MCP propio y mínimo en Python que envuelve MetricFlow (`mf`) local**. Sin dbt platform.
- **Agente vendedor (externo, sprint 6):** un agente de venta mínimo inspirado en **AdCP** (Advertising Context Protocol, construido sobre MCP) que describe el inventario del marketplace a agentes compradores usando las mismas métricas gobernadas. Leer la especificación pública de AdCP antes de implementarlo y proponer el alcance mínimo.

## 5. Calidad y gobernanza

- `unique`, `not_null`, `relationships` en todas las claves; `accepted_values` en estados.
- Tests singulares de negocio (p. ej. máx. 1 puja `won` por subasta; `clearing_price <= winning_bid`).
- Source freshness sobre `loaded_at`. Severidad `error` para integridad, `warn` para anomalías de negocio.
- **Catálogo de defectos (sprint 5):** inyectar fallos a propósito en un dataset **separado** (`raw_product_analytics_defects`), nunca en el original: duplicados, carga tardía, precio en moneda equivocada, schema drift. Documentar en `docs/defect_catalog.md`: defecto, dónde, qué lo detecta y cómo se corrige.
- Documentación en YAML; cada modelo empieza su `description` con su grain.

## 6. Coste en BigQuery

- Trabajar dentro de las cuotas gratuitas. **Avísame antes de cualquier consulta o modelo que escanee mucho o pueda generar coste.**
- Marts grandes: partición por fecha y clustering por `ad_unit_id`. Medir bytes escaneados antes y después (versión ligera).

## 7. Sprints (1 semana cada uno; plan en `docs/sprint_N_plan.md`)

| Sprint | Objetivo | Definition of Done |
|---|---|---|
| 1 | Repo + staging del embudo | Spec 01 implementada; `dbt build` en verde; freshness en WARN esperado; README mínimo |
| 2 | Intermediate + marts | `fct_ad_auctions` y `mart_ad_yield_daily` con tests; staging de destacados |
| 3 | Capa semántica | Métricas clave en MetricFlow + `docs/metrics.md`; consultas `mf query` funcionando |
| 4 | Agente copiloto | Servidor MCP propio sobre MetricFlow; el agente responde solo vía capa semántica; 30 preguntas de evaluación con respuesta correcta |
| 5 | Guardrails y fallos | Defectos inyectados y detectados; límites a recomendaciones de floor; registro de respuestas del agente |
| 6 | Acción supervisada + agente vendedor AdCP + demo | Agente propone cambios de floor con justificación y aprobación; validación con los experimentos del dataset; agente vendedor AdCP mínimo; README de portafolio y vídeo de 3 min |

**MVP presentable:** sprints 1–3 + README. Si falta tiempo, se recorta desde el final (el agente vendedor AdCP es lo primero que se recorta).

**Stack decidido:** dbt Fusion engine (local, sin dbt platform) + MetricFlow local en .venv Python 3.12, MCP propio en Python. Pregúntame antes de añadir cualquier otra herramienta.

## 8. Repo y seguridad

- `.gitignore`: `target/`, `dbt_packages/`, `logs/`, `.env`, `profiles.yml`, `*.json` (con excepciones explícitas si hacen falta).
- `profiles.yml` y claves de cuenta de servicio NUNCA en el repo.
- README como landing page al final: problema de negocio, arquitectura, decisiones y trade-offs, métricas, hallazgos, limitaciones y cómo ejecutarlo.

## 9. Tu primera tarea

**No construyas nada todavía.**
1. Lee este brief y `specs/01_staging_ad_funnel.md`.
2. Propón el plan del Sprint 1 (historias, estimación en horas y criterios de aceptación) en `docs/sprint_1_plan.md`.
3. Pregúntame lo que necesites: versión de dbt, nombre del dataset destino de dbt y cualquier duda de la spec.
4. Espera mi confirmación antes de escribir código.
