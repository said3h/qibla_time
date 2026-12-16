# Duas: contexto y repeticiones de cuatro entradas

Fecha: 2026-09-13. Sin commit ni push.

## Decisiones y fuentes

| ID conservado | Cambio | Fuente |
| --- | --- | --- |
| morning_3 | Titulo vespertino en 11 idiomas; categoria night; times night; count 3 en todos los idiomas | https://sunnah.com/tirmidhi:3604b indica tres veces al llegar la tarde |
| after_prayer_5 | Muslim 597a y count 1; titulo de cierre del dhikr tras la oracion | https://sunnah.com/muslim:597a: formula final tras 33 glorificaciones, 33 alabanzas y 33 takbir |
| zikr_5 | At-Tirmidhi 3383, count neutro 1, times general | https://sunnah.com/tirmidhi:3383 respalda la formula corta, sin prescribir 10/100 |
| zikr_6 | Al-Bukhari 8, count neutro 1, times general | https://sunnah.com/bukhari:8 respalda el contenido de la profesion de fe, no una rutina de 100 repeticiones |

En zikr_6 la referencia respalda el significado de la shahada, no se presenta
el texto aislado como cita literal completa del hadith ni como dhikr diario
con numero prescrito. Count 1 es neutro y no se muestra como badge en la UI;
no significa que se prohiba repetir. Se elimina solo la prescripcion numerica
sin soporte. No se infieren recompensas ni instrucciones nuevas.

after_prayer_5: se completa el aleman para incluir el poder sobre todas las
cosas, se retira del neerlandes la variante dar vida/muerte ausente del arabe,
y se corrige la concordancia portuguesa. No se cambia el arabe/transliteracion.
El titulo portugues de zikr_5, traducido erroneamente como lista de Allah,
se sustituye por el nombre transliterado de la formula.

Referencia y source quedan alineados con las colecciones consultadas en los
11 idiomas. Categorias de after_prayer_5 y zikr_5/6 no cambian. No se eliminan
IDs ni duplicados. morning_3 conserva su ID historico pese a pasar a night,
para mantener favoritos; protection_1 no se toca en este bloque.

## Limites

El cierre de after_prayer_5 no pretende mostrar la secuencia completa 33/33/33;
es la formula final, como indica su titulo. El formato de partes podria usarse
para una futura secuencia completa, pero no se amplia aqui el contenido.
Las tres traducciones ajustadas son propias; revision independiente recomendada.
No se certifica el resto del dataset ni las traducciones no revisadas.

## Validacion

Test nuevo para los 11 idiomas, contadores, referencias, contexto nocturno,
ausencia de la variante mezclada y conservacion de 200 IDs.
Se actualiza el test anterior de la referencia alemana de morning_3.
Informes generales regenerados; sin prueba visual en dispositivo.
