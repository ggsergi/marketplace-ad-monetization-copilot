# Brief para Claude Code: Marketplace Ad Monetization — Pricing & Revenue Lab (v4)

> Guarda este fichero como `BRIEF.md` en la raíz del repo y léelo antes de cada tarea.
> Responde siempre en español. Escribe código, nombres de modelos, YAML y README en inglés.
> Las specs de cada tarea viven en `specs/` (empieza por `specs/01_staging_ad_funnel.md`).

Working agreements are in CLAUDE.local.md (not versioned)

## 1. Visión

**Producto:** un laboratorio de pricing y revenue management sobre la monetización publicitaria de un marketplace de coches. Datos limpios en dbt y, encima, análisis de decisiones de precio con recomendación de negocio.

**Pregunta de negocio:** ¿qué estructura de precios mínimos (floors) maximiza el ingreso publicitario del marketplace sin hundir la ocupación ni la experiencia del usuario, y cómo lo demostramos con datos?

**Qué demuestra:** criterio de pricing y revenue management (elasticidad, precio óptimo, segmentación, precios dinámicos), experimentación e inferencia causal, business cases comunicados a dirección, y una base de datos fiable en dbt.

**Dos fuentes de ingreso del marketplace:**
1. Publicidad programática (embudo petición → puja → impresión → clic).
2. Destacados pagados por vendedores (`raw_listing_promotions`).

**Fuera de alcance:** machine learning complejo, tiempo real, datos reales.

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

**Hechos conocidos del dataset:** 202.600 subastas sin pujas (~5,8%); ~158.700 pujas ganadas sin impresión (~5,4%); 2,58 M de pujas por debajo del floor; 551 k pujas en timeout. Todos los precios (floor, pujas y precio final) están en USD (ver spec 02, decisión 1).

## 3. Decisiones de negocio ya tomadas

- **`billable_revenue`** = `clearing_price_cpm / 1000` si hay impresión servida; 0 si no. Es el único "ingreso" oficial.
- **`won_bid_value`** = valor de la puja ganada aunque no se sirva. **`unrendered_revenue_loss`** = `won_bid_value` solo de las subastas ganadas SIN impresión (cota superior). La diferencia entre puja ganadora y clearing price es el descuento del segundo precio, no una pérdida.
- Servida ≠ visible: `viewable_revenue` se modela aparte.
- La moneda va siempre en el nombre de la columna cuando se conoce.
- En la capa semántica solo `billable_revenue` se expone como "revenue", para que ni personas ni agentes sumen la métrica equivocada.

## 4. Arquitectura

```
raw (BigQuery) → staging → intermediate → marts (dbt) → análisis de pricing (SQL + Python) → memos de decisión
```

- **Motor:** dbt Fusion engine (local, sin dbt platform) + MetricFlow local en .venv Python 3.12 (opcional, sprint 6). Fusion construye modelos y tests; MetricFlow se instalaría aparte (no soporta Python 3.14).
- **Staging:** 1 modelo por tabla raw, mismo grain, solo renombrar/tipar. Materialización `view`.
- **Intermediate:** agregar ANTES de unir (p. ej. pujas → subasta, clics → impresión).
- **Marts:**
  - `fct_ad_auctions` — 1 fila por subasta con todo el embudo, `billable_revenue`, `won_bid_value` y `unrendered_revenue_loss`. Test `unique` en `auction_id`.
  - `mart_ad_yield_daily` — ad unit × día: requests, fill rate, impresiones, billable_revenue, eCPM, RPM, floor medio, bid density, viewability, timeout rate, unrendered rate.
  - `mart_listing_promotions_daily` (sprint 4) — ingresos de destacados por producto y día.
- **Análisis de pricing:** carpeta `analysis/` con un notebook de Python (o SQL) por lección del laboratorio, leyendo de los marts. Python en un `.venv` con Python 3.13.
- **Memos de decisión:** carpeta `docs/memos/`, una página por lección: hallazgo, recomendación, riesgo y cómo se validaría con un experimento.
- **Aparcado para el final (opcional):** capa semántica con MetricFlow, agente supervisado vía MCP y agente vendedor AdCP. No construir nada de esto salvo que Sergi lo pida.

## 5. Calidad y gobernanza

- `unique`, `not_null`, `relationships` en todas las claves; `accepted_values` en estados.
- Tests singulares de negocio (p. ej. máx. 1 puja `won` por subasta; `clearing_price <= winning_bid`).
- Source freshness sobre `loaded_at`. Severidad `error` para integridad, `warn` para anomalías de negocio.
- **Detección de anomalías (sprint 2):** tests del mart que detectan las anomalías que ya trae el dataset.
- **Catálogo de defectos (opcional, sprint 6):** inyectar fallos a propósito en un dataset **separado** (`raw_product_analytics_defects`), nunca en el original: duplicados, carga tardía, precio en moneda equivocada, schema drift. Documentar en `docs/defect_catalog.md`: defecto, dónde, qué lo detecta y cómo se corrige.
- Documentación en YAML; cada modelo empieza su `description` con su grain.

## 6. Coste en BigQuery

- Trabajar dentro de las cuotas gratuitas. **Avísame antes de cualquier consulta o modelo que escanee mucho o pueda generar coste.**
- Marts grandes: partición por fecha y clustering por `ad_unit_id`. Medir bytes escaneados antes y después (versión ligera).

## 7. Sprints (1 semana cada uno; plan en `docs/sprint_N_plan.md`)

| Sprint | Objetivo | Definition of Done |
|---|---|---|
| 1 | Repo + staging del embudo | Spec 01 implementada; tests pasando; freshness en WARN esperado |
| 2 | Intermediate + marts | `fct_ad_auctions` y `mart_ad_yield_daily` con tests (incluida la detección de anomalías del dataset) y documentación |
| 3 | Laboratorio de pricing I | Lecciones 1-3: puente de ingresos, curva de demanda y elasticidad, precio mínimo óptimo. Notebook + memo por lección |
| 4 | Laboratorio de pricing II | Lecciones 4-5: segmentación de precios y precios dinámicos/estacionalidad. Lección 4b: arquitectura de precios (destacados), con staging de `raw_listing_promotions` y `mart_listing_promotions_daily` |
| 5 | Laboratorio de pricing III | Lecciones 6-7: experimentación (potencia, IC, diferencias en diferencias) con los experimentos del dataset; business case final para dirección |
| 6 (opcional) | Automatización con límites | Reglas para que un agente proponga cambios de floor dentro de límites y con aprobación humana. También opcionales: MetricFlow y catálogo de defectos inyectados |

**MVP presentable:** sprints 1–3 + README. Si falta tiempo, se recorta desde el final.

**Cómo funcionan los sprints 3-5:** Sergi aprende cada lección con su profesor (fuera del repo) y escribe una spec corta por lección. Claude Code implementa el notebook y los gráficos; Sergi escribe el memo de decisión. No adelantes análisis que no estén en una spec.

**Stack decidido:** dbt Fusion (local, sin dbt platform) para modelos y tests; Python 3.13 en `.venv` para los análisis (pandas, matplotlib, google-cloud-bigquery, db-dtypes, pyarrow, ipykernel). Pregúntame antes de añadir cualquier otra herramienta o paquete.

## 8. Repo y seguridad

- `.gitignore`: `target/`, `dbt_packages/`, `logs/`, `.env`, `profiles.yml`, `*.json` (con excepciones explícitas si hacen falta).
- `profiles.yml` y claves de cuenta de servicio NUNCA en el repo.
- README como landing page al final: problema de negocio, arquitectura, decisiones y trade-offs, métricas, hallazgos, limitaciones y cómo ejecutarlo.

## 9. Siguiente tarea

Sprint 3, lección 1 del laboratorio de pricing: puente de ingresos. Esperar la spec de la lección, que escribe Sergi; no adelantar análisis. Pistas de partida en la retro de `docs/sprint_2_plan.md`.
