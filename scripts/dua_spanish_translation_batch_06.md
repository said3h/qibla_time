# Duas: traduccion espanola y alineacion, lote 6

Fecha: 2026-09-13. Sin commit ni push.

## Correcciones contrastadas

- hisn_salah_opening_31: se restaura la peticion de refugio arabe que ya
  figuraba en transliteracion y traducciones. Se separan dos frases pegadas
  en la transliteracion. Fuente: https://sunnah.com/hisn:31.
- hisn_morning_evening_75: la fuente existe como Hisn al-Muslim 75a,
  no como 75. Se corrige reference y las referencias de los 11 idiomas.
  Fuente: https://sunnah.com/hisn:75a. Esto corrige la duda del lote anterior;
  no se atribuye a este texto una autenticacion independiente del hadith.
- hisn_morning_evening_79: referencia 78, no 79. Se elimina la instruccion
  arabe intercalada y la instruccion inglesa de la transliteracion; se
  completa la transliteracion de la variante vespertina. Ambas variantes
  se conservan en parrafos separados, sin convertirlas en una sola formula
  ni cambiar count. Fuente: https://sunnah.com/hisn:78.
- hisn_morning_evening_83: referencia 82, no 83. Se elimina el Allah extra
  en la formula la ilaha illa anta. El error tambien aparece en la ficha
  Hisn, pero el arabe de https://sunnah.com/abudawud:5090 confirma la forma
  correcta; coincide con la transliteracion y traducciones locales.
  Fuente de la entrada: https://sunnah.com/hisn:82. Se conserva count 3.

Las cuatro traducciones espanolas se sustituyen por traducciones propias
del significado arabe, no oficiales ni certificadas. Se recomienda revision
religiosa independiente. No se anaden comentarios dentro del contenido.

## Limites y pendientes

Se conservan 200 entradas, IDs, favoritos, categorias, contadores y los textos
traducidos de los otros idiomas. La entrada 79 sigue conteniendo dos variantes,
como antes: una futura UI de variantes debe distinguir su contexto sin
obligar a recitarlas juntas. No se cambia arquitectura en este bloque.
La repeticion parcial indicada en Hisn 31 no se convierte en count 3 del
dua completo: queda para la revision de contadores y su representacion.

Con este lote hay 48 cuerpos espanoles y dos titulos corregidos respecto
al comienzo de las tandas. No quedan cuerpos espanoles identicos al ingles;
esto no significa que todo el dataset haya pasado una revision religiosa.
Otros idiomas, transliteraciones ausentes, contadores y duplicados quedan
para sus bloques correspondientes. No se ha hecho prueba visual en movil.

## Validacion

Tests del modelo ampliados para las cuatro entradas, las referencias, la
restauracion arabe, la ausencia de instrucciones y las dos variantes.
Informes generales regenerados con el nuevo contenido.
