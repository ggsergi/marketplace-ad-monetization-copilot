# Memo 01: ¿qué mueve el ingreso publicitario?

Periodo: 01/08 a 29/09/2026. Datos sintéticos. Detalle y gráficos en `analysis/01_revenue_bridge.ipynb`.

## Hechos

**El volumen explica casi todo.** En USD de ingreso facturable por día:

| Comparación | Antes | Después | Volumen | Fill | Precio (eCPM) |
|---|---|---|---|---|---|
| Pico (01-05/08) → semana posterior (08-14/08) | 76,03 | 34,43 | -34,51 | -0,94 | -6,14 |
| Crecimiento: 08-21/08 → 16-29/09 | 36,08 | 62,20 | +25,03 | +0,35 | +0,74 |

**Pico de agosto**
- El eCPM era más alto en el pico (1,26 frente a 1,07 USD) solo por mezcla: había más peso de ad units caros de escritorio. Los 21 ad units tenían un eCPM menor durante el pico que después.
- 372 usuarios de escritorio (el 1,4%) hicieron el 54% de las peticiones y generaron el 66% del ingreso del pico (252 USD). Hicieron 200 peticiones o más cada uno en 5 días; el máximo en móvil fue 56.
- La viewability de esos usuarios fue del 23%, frente al 65% del resto. Su CTR fue del 0,03%, frente al 0,13%.
- Sin ellos no hay pico: 34.945 peticiones diarias, frente a 40.924 la semana siguiente.
- El patrón es compatible con tráfico automatizado. Los datos no lo prueban ni identifican el origen.

**Crecimiento de tráfico**
- Las peticiones diarias suben un 69% y el ingreso un 72%. Match rate +0,5%, RPM +1,8%, pujas por subasta -1,9%.
- Crecen los usuarios (+43%) y las peticiones por usuario (+18%).
- Los usuarios intensivos (200 peticiones o más en 14 días) no desaparecen tras el pico. Son el 11% de las peticiones antes y después del crecimiento, y el 17-18% del ingreso, con la misma viewability del 23%.
- Entre el resto de usuarios, nuevos y antiguos tienen la misma viewability (65%) y un RPM parecido (0,79 y 0,81 USD).
- Sin usuarios intensivos, las pujas por subasta bajan un 1,8% (de 2,68 a 2,63). La bajada se repite en escritorio (-2,2%), móvil (-1,7%) y tablet (-2,4%), y en los 18 ad units con volumen.
- Esa bajada no se nota en el precio: el eCPM sube un 1,6% y el floor marca el precio en el 36,4% de las impresiones, frente al 36,8% de antes.
- El peso del floor depende mucho del inventario: marca el precio en el 42% de las impresiones de móvil y en el 29% de las de escritorio. Por ad unit va del 24% (`au_056`) al 51% (`au_042`).

**Duplicación de demanda (sin usuarios intensivos)**
- De 2,68 pujas por subasta, solo 2,20 son compradores (DSP) distintos: 1,22 pujas por comprador. En escritorio son 1,25 y en móvil 1,19.
- La bajada de pujas por subasta con el crecimiento es menos duplicación (1,22 → 1,19), no menos compradores (2,20 → 2,21).
- En el 27% de las subastas con pujas, un mismo DSP puja por dos o más SSP. Tras el crecimiento es el 25%.
- Ningún SSP tiene demanda exclusiva: los 6 DSP llegan por los 3 SSP en ambos periodos. Dentro de cada subasta, entre el 78% y el 86% de las pujas ganadoras son de un DSP que en esa subasta solo pujó por ese SSP.

**au_053 y au_054 (12-15/09)**
- Frente a los mismos días de la semana anterior, las peticiones suben un 66% y un 69%, y los ingresos un 68% en ambas. El RPM no cambia (±1%). El control (`au_050` y `au_051`) sube un 10%.
- Entre el 15/08 y el 11/09 la página de anuncio se sirvió con los layouts A, B y C. El C no tenía la posición `mid`, que es la de estos dos ad units. El salto coincide con su retirada.

**Días sin peticiones**
- Los 11 casos son de tres ad units de la página `compare`, que casi no tenía tráfico en agosto. Se esperaban 1,3 peticiones diarias como mucho.
- Ingreso perdido estimado: 0,005 USD. Dos de los 11 días (01/08) no se pueden estimar porque no hay días anteriores.

**Limitaciones**
- El bridge muestra dónde se mueven los ingresos, no por qué. Además trata las palancas como independientes, aunque no lo son: un cambio de floor mueve el fill y el eCPM a la vez.
- El corte de 200 peticiones por usuario es una elección del análisis. En el pico, con un corte de 60 el resultado es casi el mismo (387 usuarios, 54% de las peticiones).

## Recomendación

**1. Prioridad alta: tratar el tráfico inválido (IVT) como un riesgo de confianza, no como ingreso.**
El 54 % de las peticiones del pico de agosto procede de un grupo reducido de usuarios con comportamiento compatible con bots o scrapers, y este tráfico sigue representando el 17-18 % del ingreso diario. Durante el pico, el eCPM de cada posición fue menor que después. Hoy, en cambio, ese tráfico se paga más caro que el resto (eCPM de 1,59 frente a 1,02 USD), lo que aumenta la exposición a devoluciones. El ingreso afectado (252 USD en el pico) está expuesto a devoluciones, pero el coste real es otro: recuperar la confianza de un comprador cuesta mucho más que perderla.
- Escalar a Producto e Ingeniería para identificar el origen y filtrar este tráfico (filtros de IVT del ad server y detección de bots en la web).
- Informar de forma proactiva a los socios de demanda antes de que lo detecten en sus auditorías.
- Añadir una alerta permanente de usuarios con un volumen anómalo de peticiones (propuesta de test P9, pendiente de spec).

**2. Buena noticia: el crecimiento de tráfico es sano. Vigilar la calidad de la demanda.**
Las peticiones crecen un 69 % y el ingreso un 72 %, con match rate, RPM, visibilidad y compradores únicos por subasta estables. El crecimiento viene de más usuarios y más peticiones de anuncio por usuario.
- Seguir los compradores únicos por subasta (no solo las pujas por subasta) y el % de subastas donde el floor marca el precio.
- Antes de incorporar un nuevo SSP o reseller, medir qué demanda exclusiva aporta. Hoy los tres SSP dan acceso a los mismos compradores: añadir intermediarios aumentaría la duplicación de pujas, no la competencia real.

**3. Validar antes de actuar: el aumento de au_053 y au_054 tras retirar el layout C.**
Las dos posiciones crecen un 66-69 % en peticiones e ingresos, pero puede tratarse de ingreso redistribuido entre posiciones y no de ingreso nuevo.
- Antes de extender el cambio a otras páginas, comprobar que sube el page RPM (ingreso publicitario por cada 1.000 páginas vistas) y que las métricas del portal (contactos y leads por visita) no empeoran.

**4. Sin acción: los 11 días sin peticiones.**
Corresponden a posiciones casi sin tráfico, con un impacto estimado de 0,005 USD.
- Como criterio general: dimensionar siempre el impacto (volumen × precio) antes de escalar una incidencia.
