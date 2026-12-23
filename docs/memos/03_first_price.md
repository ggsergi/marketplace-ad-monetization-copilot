# Memo 03: ¿cómo cambia el floor óptimo si pasamos a first price?

Periodo: 01/08 a 29/09/2026. Datos sintéticos. Detalle, validaciones y gráficos en `analysis/03_first_price.ipynb`.

## Hechos

**Cómo se ha medido**
- Se toman las pujas del dataset como lo que cada comprador está dispuesto a pagar. Se generaron en second price, donde lo racional es pujar ese valor.
- En first price, el comprador rebaja su puja (bid shading). s mide lo bien que lo hace:
  - Con s = 1 paga solo el floor o la segunda puja, lo que sea mayor. Es lo mismo que second price.
  - Con s = 0 pagaría su puja entera.
  - Se simulan tres escenarios: s = 1, 0,8 y 0,5.
- Todo lo demás es igual que en la lección 2:
  - Sin los 914 usuarios intensivos.
  - Mismos floors de prueba: de 0,10 a 5,00 USD.
  - Mismo render rate por ad unit.
- Con s = 1, la simulación reproduce exactamente la lección 2: mismos ingresos por ad unit, mismos floors óptimos y mismos totales (37,95 USD/día con los floors actuales y 38,18 con el óptimo).

**Floor óptimo por ad unit, dentro de cada escenario**
- El uplift compara simulación con simulación, con el mismo s en los dos lados:

  | s | USD/día con floors actuales | USD/día con el óptimo | Uplift | USD/mes |
  |---|---|---|---|---|
  | 1 | 37,95 | 38,18 | +0,61% | 6,9 |
  | 0,8 | 43,60 | 43,65 | +0,13% | 1,7 |
  | 0,5 | 52,07 | 52,38 | +0,58% | 9,1 |

- La dirección del cambio depende de s:
  - Con s = 1, el óptimo está por encima del floor actual en 16 de 21 ad units, igual en 4 y por debajo en 1.
  - Con s = 0,8, por encima en 10, igual en 3 y por debajo en 8.
  - Con s = 0,5, por debajo en los 21.
- Mayores uplifts en USD:
  - Con s = 1: `au_056`, 2,4 USD/mes.
  - Con s = 0,8: `au_056`, 0,5 USD/mes, y `au_048`, 0,5 USD/mes.
  - Con s = 0,5: `au_048`, 2,5 USD/mes, y `au_054`, 1,7 USD/mes.

**Cómo cambia el floor óptimo con s**
- Al bajar s, el floor óptimo baja o se queda igual. No sube en ningún ad unit.
  - s = 0,8 frente a s = 1: baja en 19 de 21 ad units, de media −0,105 USD. `au_059` y `au_061` no cambian.
  - s = 0,5 frente a s = 1: baja en los 21, de media −0,288 USD, con bajadas de 0,10 a 0,65 USD.
- Las bajadas más grandes están en los ad units con el floor más alto: `au_041` (−0,65), `au_056` (−0,60) y `au_057` (−0,55), con s = 0,5.
- Es una consecuencia de la fórmula. El precio es s × base + (1 − s) × puja máxima, y el floor solo mueve la base. Con un s menor, subir el floor añade menos por cada subasta vendida, y cuando la subasta no se vende se sigue perdiendo entera.

**Un mismo floor para todo el inventario**

| s | Mejor floor único | USD/día con ese floor | Floors actuales frente a ese floor |
|---|---|---|---|
| 1 | 0,50 USD | 36,67 | +3,5% |
| 0,8 | 0,40 USD | 42,60 | +2,3% |
| 0,5 | 0,30 USD | 51,85 | +0,4% |

- El mejor floor único baja al bajar s.
- Los floors actuales por ad unit rinden más que el mejor floor único en los tres escenarios, pero cada vez por menos.

**Límites**
- s es un supuesto, no un dato. En la realidad se estima con experimentos o con los logs de pujas, y este dataset no tiene logs de first price.
- Se supone el mismo s para todos los DSP y ad units.
- Los compradores no cambian lo que están dispuestos a pagar al cambiar el floor.
- La diferencia de nivel de ingresos entre escenarios (37,95, 43,60 y 52,07 USD/día con los floors actuales) la produce el supuesto de s, no los datos. Con valoraciones fijas, un s menor siempre cobra más. Lo comparable es el floor óptimo y el uplift dentro de cada escenario.
- Como en la lección 2, el render rate de cada ad unit se supone constante y el uplift es un techo: está calculado con un floor único por ad unit y supone que los compradores no reaccionan.

## Recomendación

1. No mover los floors a ciegas al pasar a first price. Según cómo sombreen los compradores (s), el floor óptimo sube (s = 1: 16 de 21 ad units) o baja (s = 0,5: los 21). Sin conocer s, un cambio general puede ir en la dirección equivocada.

2. Primero, estimar el shading, una vez en first price. Hoy no se puede: en second price no hay shading. Propongo un test de floor con grupo de control en un ad unit de mucho volumen (por ejemplo au_056) y comparar el resultado con lo que predice cada escenario de s. Antes hay que calcular esas predicciones para el floor del test. El test mide el efecto total, que incluye también cómo reaccionan los compradores al floor, así que la estimación de s será aproximada. En paralelo, comprobar si tenemos acceso a las pujas de Prebid a nivel de subasta, que en first price permitirían estimarlo sin test.

3. Usar el s estimado como hipótesis de partida para el resto del inventario, y validarlo en 2 o 3 ad units de distinto tipo antes de mover floors de forma general, porque el modelo supone el mismo s para todos.

4. Mantener floors distintos por ad unit. Rinden más que un floor único en los tres escenarios (+3,5 % con s = 1, +0,4 % con s = 0,5). Con un uplift máximo del 0,6 %, el ajuste fino de floors sigue por detrás del tráfico inválido y la segmentación (memo 02).
