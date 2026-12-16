# Duas: traduccion espanola, lote 1

Fecha: 2026-09-13.

## Alcance

Ocho cuerpos `translations.es.translation` corregidos. Los titulos ya estaban
en espanol y se conservaron. No se modificaron IDs, arabe, transliteracion,
referencias, categorias, contadores, favoritos ni otros idiomas.

Traducciones al espanol redactadas para este proyecto a partir del arabe ya
presente, contrastado con las entradas de Hisn al-Muslim en Sunnah.com. El ingles
se utilizo como apoyo, no como sustituto del arabe. No son traducciones espanolas
oficiales extraidas de Sunnah.com ni cuentan con certificacion de un revisor
religioso independiente. Se recomienda esa revision antes de publicarlas como
contenido revisado por especialistas.

## Entradas y fuentes consultadas

| ID | Contexto | Referencia contrastada |
| --- | --- | --- |
| hisn_salah_opening_29 | Apertura de la oracion | [Hisn 29](https://sunnah.com/hisn:29) |
| hisn_salah_opening_30 | Apertura de la oracion | [Hisn 30](https://sunnah.com/hisn:30) |
| hisn_salah_ruku_33 | Inclinacion | [Hisn 33](https://sunnah.com/hisn:33) |
| hisn_salah_ruku_34 | Inclinacion | [Hisn 34](https://sunnah.com/hisn:34) |
| hisn_salah_ruku_35 | Inclinacion | [Hisn 35](https://sunnah.com/hisn:35) |
| hisn_salah_ruku_36 | Inclinacion | [Hisn 36](https://sunnah.com/hisn:36) |
| hisn_salah_ruku_37 | Inclinacion | [Hisn 37](https://sunnah.com/hisn:37) |
| hisn_salah_rise_38 | Al levantarse de la inclinacion | [Hisn 38](https://sunnah.com/hisn:38) |

Las referencias largas, notas del editor e instrucciones de repeticion de las
paginas no se insertaron en el texto visible. En Hisn 33, el count existente de 3
se conserva. Se ha comprobado el contenido referido, no se ha hecho una nueva
evaluacion de autenticidad de las cadenas de transmision.

## Caso apartado: hisn_salah_opening_31

La [fuente Hisn 31](https://sunnah.com/hisn:31) contiene una invocacion final de
refugio frente a Satanas. El ingles y la transliteracion del dataset la incluyen,
pero el arabe almacenado termina antes. No se tradujo esta entrada en este lote:
requiere alinear los tres campos, revisar la extraccion previa de instrucciones
y comprobar el contador. No basta con traducir el ingles sin mas.

## Pendientes conservados

- La categoria interna `after_prayer` de estas entradas no corresponde con su
  contexto durante la oracion. No se cambia en una tarea limitada a traduccion:
  revisar posteriormente categorias, filtros y su localizacion.
- Las cuatro parejas duplicadas siguen intactas.
- sleep_4, food_5, mosque_5, protection_3 y protection_5 siguen intactos.
- Restan 40 cuerpos espanoles identicos al ingles, frente a los 48 iniciales.
- Los otros idiomas mantienen sus pendientes del informe general.

## Comprobaciones

- Comparacion estructurada con el dataset anterior: exactamente ocho cambios,
  todos en `translations.es.translation`; total conservado de 200 Duas.
- Tests Flutter por ID para verificar que el modelo resuelve el texto espanol,
  conserva arabe/referencia/count y no vuelve a la copia inglesa.
- El informe general se regenera con el nuevo SHA-256 y los pendientes restantes.
- No se ha realizado prueba visual en dispositivo en este lote.
