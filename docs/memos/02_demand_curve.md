# Memo 02: ¿cuánto se gana cambiando el precio mínimo (floor)?

Periodo: 01/08 a 29/09/2026. Datos sintéticos. Detalle, validaciones y gráficos en `analysis/02_demand_curve.ipynb`.

## Hechos

**Cómo se ha medido**
- Se simula cada subasta con su puja más alta y su segunda puja (incluidas las que quedaron por debajo del floor). Una subasta se vende si la puja más alta llega al floor, y paga el floor o la segunda puja, lo que sea mayor.
- Se excluyen 914 usuarios intensivos (el 0,65%), que hacen el 16,5% de las peticiones y el 24,8% del ingreso. Todos son de escritorio, con viewability del 23% (frente al 65%) y CTR del 0,03% (frente al 0,12%). Además se pagan más caros: eCPM de 1,50 USD (los 372 del pico de agosto) y 1,60 USD (el resto) frente a 1,01 USD, un +49% y un +58%. Con los usuarios intensivos incluidos, el uplift total también es del +0,6 % y el mejor floor único pasa de 0,50 a 0,55 USD, así que las conclusiones no cambian.
- La simulación reproduce el ingreso real con un 1% de diferencia y vende exactamente las mismas subastas que se ganaron en la realidad. La diferencia es el +0,01 USD que el precio real suma y la simulación no.

**Floor actual**
- Cada uno de los 21 ad units tiene un único floor durante los 60 días, de 0,25 a 1,60 USD. No cambia con la hora, el dispositivo, el país ni el layout.

**Floor óptimo**
- Con el floor óptimo de cada ad unit, el ingreso subiría un 0,6%: de 37,95 a 38,18 USD/día, unos 6,9 USD/mes (9,5 USD/mes con los usuarios intensivos).
- El óptimo está por encima del floor actual en 16 de 21 ad units, coincide en 4 y queda por debajo en uno con muy poco tráfico.
- La mayor ganancia en USD está en `au_056`: de 1,30 a 1,80 USD, +1,0%, 2,4 USD/mes. Con 1,80 USD, sus subastas vendidas bajarían del 91,8% al 85,1% (-7%).
- En porcentaje gana más `au_057`: +1,5%, de 1,15 a 1,65 USD.
- Volumen de los dos: `au_056` tuvo 216.981 subastas en los 60 días y `au_057`, 26.109 (sin usuarios intensivos).
- Las curvas son planas cerca del máximo. En 19 de 21 ad units, el floor actual ya da al menos el 99% del ingreso máximo. Las excepciones son `au_056` y `au_057`.
- Un mismo floor para todo el inventario rendiría como mucho 36,67 USD/día (con 0,50 USD), un 3,4% menos que los floors actuales. Visto al revés, los floors actuales rinden un 3,5% más que el mejor floor único (36,67 → 37,95 USD/día).

**Sensibilidad**
- Subir el floor un 10% quita un 3,0% de subastas vendidas y suma un 0,3% de ingreso. Bajarlo un 10% añade un 2,7% de subastas vendidas y resta un 0,6% de ingreso.
- La elasticidad de las subastas vendidas va de -0,13 en `au_056` (floor alto) a -0,53 en `au_048`.
- No hay precipicios: ningún paso de 0,05 USD hace caer el ingreso más de un 5%. El peor paso resta un 2,1% en el total y hasta un 4,0% en un ad unit, siempre con floors de 3,65 USD o más, lejos de los actuales.

**Límites**
- En la simulación los compradores no cambian su forma de pujar al cambiar el floor.
- El uplift es un techo (upper bound) porque supone que los compradores no reaccionan. Además, está calculado con un floor único por ad unit; la segmentación (floors distintos por dispositivo, país, etc.) se trata en la lección 4.
- Es second price; first price se tratará en la lección 3.
- El render rate de cada ad unit se supone constante, sea cual sea el floor.
- La segunda puja puede ser del mismo comprador que la primera (duplicación, memo 01). La simulación mantiene la regla de precio observada en los datos.
- La simulación da la hipótesis; el experimento la confirma.

## Recomendación

1. No cambiar los floors de forma general. Con la segmentación actual (un floor fijo por ad unit) estamos cerca del óptimo: el margen máximo es de un +0,6 %, y es un techo. Descartamos también un floor único para todo el inventario, que rendiría un 3,4 % menos.

2. Prioridad 1: tráfico inválido. 914 usuarios (todos desktop, 23 % de viewability frente al 65 % del resto) generan el 16,5 % de las peticiones y el 25 % de los ingresos, y se pagan un 50-60 % más caros. Propongo dimensionar el riesgo de devoluciones y revisar con los SSPs su filtrado de IVT antes de cualquier optimización de precio.

3. Prioridad 2: segmentar. Hoy los floors no cambian con ningún factor. Los floors actuales por ad unit rinden un 3,5 % más que el mejor floor único, lo que indica que separar compradores distintos genera valor. Propongo simular por separado dispositivo, hora y país, y empezar por la variable que más aporte (lección 4).

4. Prueba controlada en au_056 (floor de 1,30 a 1,80 USD). Es el ad unit con más ganancia en USD (+2,4 USD/mes, +1,0 %); au_057 gana más en % (+1,5 %) pero menos en USD. Elegimos au_056 porque tiene unas 8 veces más subastas que au_057, lo que debería permitir medir antes el resultado (el tiempo exacto se calculará en la lección 6). El riesgo está acotado: no hay precipicios cerca y, según la simulación, las subastas vendidas bajarían un 7 %. El objetivo no es el uplift, sino medir cómo reaccionan los compradores, algo que la simulación no puede saber.
