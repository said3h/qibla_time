# Duas: traduccion espanola, lote 4

Fecha: 2026-09-13.

## Cambios

Seis cambios solo en translations.es.translation. Traducciones propias del
significado del arabe, no traducciones oficiales de Sunnah.com ni certificadas
por un especialista. Se recomienda revision religiosa independiente.

| ID | Fuente consultada |
| --- | --- |
| hisn_salah_before_salam_63 | [Abu Dawud 985](https://sunnah.com/abudawud:985), misma peticion; la ficha Hisn 63 devolvio HTTP 429 |
| hisn_salah_before_salam_64 | [Hisn 64](https://sunnah.com/hisn:64) |
| hisn_salah_before_salam_65 | [Hisn 65](https://sunnah.com/hisn:65) |
| hisn_after_salam_71 | [Hisn 71](https://sunnah.com/hisn:71), Ayat al-Kursi, Coran 2:255 |
| hisn_after_salam_72 | [Hisn 72](https://sunnah.com/hisn:72) |
| hisn_after_salam_73 | [Hisn 73](https://sunnah.com/hisn:73) |

Se conserva la referencia corta del dataset, incluido Hisn 63 cuya ficha no
pudo verificarse directamente. Su peticion se contrasto con Abu Dawud 985.
Hisn 71 traduce kursi como sitial, sin confundirlo con arsh (Trono) ni anadir
comentarios. No se modifica el duplicado hisn_morning_evening_76 en este lote.

## Discrepancias nuevas, sin modificar automaticamente

Las siguientes observaciones comparan el contenido local con la numeracion
actual consultada de Sunnah.com. No se presupone que todas las ediciones de
Hisn tengan una numeracion identica.

| Entrada local | Hallazgo | Fuente contrastada |
| --- | --- | --- |
| hisn_morning_evening_75 | Alabanza introductoria, no Ayat al-Kursi como la ficha 75 actual | [Hisn 75](https://sunnah.com/hisn:75) |
| hisn_morning_evening_76 | Ayat al-Kursi corresponde a la ficha 75, no a las tres suras de proteccion de la 76 | [Hisn 76](https://sunnah.com/hisn:76) |
| hisn_morning_evening_78 | La ficha 78 contiene una formula distinta, la que localmente aparece bajo 79 | [Hisn 78](https://sunnah.com/hisn:78) |
| hisn_morning_evening_79 | Incluye una instruccion arabe entre las variantes de manana y tarde; su contenido aparece en la ficha 78 | [Hisn 78](https://sunnah.com/hisn:78) |
| hisn_morning_evening_80 | La peticion de perdon local corresponde a la ficha 79; la 80 es otro testimonio | [Hisn 79](https://sunnah.com/hisn:79), [Hisn 80](https://sunnah.com/hisn:80) |

Dejar estas entradas para un lote de alineacion de referencias y contenido,
manteniendo IDs para proteger favoritos. Hisn 31 sigue pendiente del lote 1.

Hisn 72: la fuente indica diez repeticiones tras Maghrib y Fajr, mientras que
el dataset tiene count 1. No se cambia el contador ni se inserta la instruccion
en el texto visible; debe corregirse en el lote de contadores, con su contexto.

## Resultado

- 200 Duas, sin eliminar entradas ni alterar arabe, IDs o demas idiomas.
- Acumulado: 34 cuerpos espanoles y dos titulos corregidos; quedan 14 cuerpos
  identicos al ingles, algunos pendientes tambien de alineacion de contenido.
- Tests ampliados para las seis traducciones; informes generales regenerados.
- Sin prueba visual en dispositivo, sin commit ni push.
