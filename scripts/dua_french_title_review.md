# Revision de los 11 titulos franceses coincidentes con ingles

La igualdad de cadenas no implica que un titulo este en ingles. En estos
11 casos son nombres o formulas arabes transliteradas. Se conservan todos;
no se modifica el dataset, la UI ni la logica productiva en este bloque.

| ID | Titulo actual | Decision |
| --- | --- | --- |
| repentance_1 | Sayyid al-Istighfar | Nombre transliterado; revisar integridad del contenido aparte. |
| gratitude_4 | Shukran liLlah | Formula transliterada, no frase inglesa. |
| after_prayer_2 | SubhanAllah | Formula transliterada. |
| after_prayer_3 | AlhamduLillah | Formula transliterada. |
| after_prayer_4 | Allahu Akbar | Formula transliterada. |
| hajj_1 | Talbiya | Nombre de la recitacion. |
| zikr_2 | Tahmid | Nombre del dhikr. |
| zikr_3 | Takbir | Nombre del dhikr. |
| zikr_4 | Astaghfirullah | Formula transliterada. |
| zikr_5 | La ilaha illa Allah | Formula transliterada. |
| zikr_8 | SubhanAllah wa biHamdihi | Formula transliterada usada como titulo. |

## Alcance y pendientes

- Cero cuerpos fr identicos al ingles tras los quince lotes.
- Estos titulos no son errores de traduccion detectados. Se mantienen
  visibles en el informe automatico: no se ocultan mediante una whitelist.
- repentance_1 termina en ma istata'tu, mientras hisn_morning_evening_80
  contiene ademas refugio, reconocimiento de favores/pecado y peticion de
  perdon. La integridad de repentance_1 requiere un bloque con contraste
  de fuente, no basta con dar por valido su titulo.
- Esta revision no valida referencias ni autenticidad de las 11 entradas.
  No modifica contadores, favoritos, categorias ni las entradas protegidas.
- Siguen pendientes los problemas documentados de contenido y la revision
  independiente del frances; no se declara terminada toda la auditoria.

## Regresion

Se agrega un test de cero cuerpos fr copiados independiente del informe
regenerable. Asi regenerar el informe no permite reintroducir silenciosamente
copias inglesas. Es una comprobacion textual, no una certificacion linguistica.
No se requiere que los titulos transliterados difieran entre idiomas.

Validacion: tests Node del auditor y git diff --check. No se vuelve a ejecutar
Flutter por este bloque documental/de auditoria; la ultima validacion de
Support fue 168 tests correctos y analyzer sin incidencias.
Sin commit ni push.
