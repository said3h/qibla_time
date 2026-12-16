# Duas: transliteraciones vacias

Fecha: 2026-09-13. Sin commit ni push.

## Alcance

Se completan 13 campos compartidos transliteration a partir del arabe local.
No se consultan ni se certifican fuentes externas en este bloque: es una
transcripcion linguistica del texto existente, no una auditoria de autenticidad.
No se anade un final ausente ni se corrige silenciosamente el arabe.
Convencion: vocales largas con macron, consonantes enfaticas con punto,
‘ para ayn; finales en pausa cuando corresponde. Revision experta recomendada.

IDs: sleep_5, repentance_3, rain_3, stress_5, gratitude_3, gratitude_4,
after_prayer_6, after_prayer_7, wudu_3, hajj_3, hajj_4, parents_3, parents_4.

wudu_3 conserva Shahidtu porque el arabe dice shahidtu, no ash-hadu.
sleep_5/rain_3/hajj_3 pueden ser fragmentos: no se amplian ni se presentan
como formulas completas verificadas. Las referencias dudosas permanecen
pendientes en su bloque, incluidas gratitude_3/4 y parents_3/4.

## Cuatro pendientes

- sleep_4, food_5 y mosque_5: protegidos por instruccion previa; intactos.
- repentance_4: el arabe local vocaliza ufuww en lugar de la forma esperada
  afuww. Ademas contiene Karim, variante que requiere contraste de fuente.
  No se inventa una pronunciacion corregida distinta al texto visible.

## Garantias y validacion

Solo cambian los 13 campos transliteration. IDs, arabe, traducciones,
referencias, contadores, categorias y partes quedan intactos.
Tests verifican los 13 valores por getDua/toDua en todos los idiomas y la
lista de cuatro vacios aplazados. Informes mecanicos regenerados.
200 entradas; no se modifica lib/ ni favoritos ni se eliminan duplicados.
Sin revision visual en dispositivo ni certificacion religiosa del dataset.
