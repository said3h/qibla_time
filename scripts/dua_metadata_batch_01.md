# Duas: contadores y referencias, bloque 1

Fecha: 2026-09-13. Sin commit ni push.

## Causa tecnica

lib/features/support/models/dua_model.dart conserva los campos localizados
count/reference cuando existen (putIfAbsent solo rellena ausencias).
Las pantallas dua_screen y dua_category_detail muestran ese count.
Por tanto, cambiar solo el contador raiz no corrige lo que ve el usuario.
No se cambia el modelo: la correccion se limita a datos contrastados.

## Cambios

| ID | Cambio | Evidencia |
| --- | --- | --- |
| hisn_sickness_148 | count 7 en los 11 idiomas; raiz ya era 7 | https://sunnah.com/hisn:148 indica siete repeticiones |
| hisn_after_salam_72 | count 1 a 10 en raiz y 11 idiomas; titulo localizado especifica despues de Fajr y Maghrib | https://sunnah.com/hisn:72 |
| sickness_5 | referencia raiz y localizada unificada como Muslim 2186 | https://sunnah.com/muslim:2186 contiene el fragmento arabe local |

La correccion de sickness_5 es SOLO bibliografica: no certifica el titulo
relativo al dolor de cabeza, la traduccion ni la integridad del texto.
La fuente no prescribe tres repeticiones; se deja su discrepancia de count
para revisar la entrada completa, no se deduce una prescripcion de una ausencia.

## Hallazgos que impiden uniformar ciegamente

| ID | Pendiente y motivo |
| --- | --- |
| morning_3 | Aleman traduce otro dua (bien del dia), no el arabe compartido. Revisar contenido y contexto antes de referencias/count. |
| sickness_4 | Formula compuesta de bismillah y refugio: requiere distinguir repeticiones parciales, no aplicar siete a todo sin verificar. |
| sickness_5 | Fragmento arabe incompleto frente a la fuente, titulo especifico no justificado, count aleman 3 frente a 1. |
| mosque_4 | Arabe truncado; aleman dice una formula de glorificacion distinta; neerlandes incluye mas contenido. Bukhari 614 contiene el inicio correcto, pero no se cambia solo su referencia para encubrir la discrepancia. |
| mosque_5 | Entrada protegida por indicacion anterior; intacta. |
| after_prayer_5 | Variantes distintas: neerlandes incluye dar vida/muerte, ausente del arabe local. No mezclar conteos/contextos de variantes. |
| zikr_5 | Conteos 1/10/100 y referencias distintas; requieren fuente exacta para la formula corta, no la formula larga. |
| zikr_6 | Conteos 1/100 sin evidencia suficiente para fijar una repeticion ritual. |

Fuentes contrastadas adicionales: https://sunnah.com/bukhari:614.
Las 242 diferencias textuales iniciales no equivalen a 242 errores: algunas
son traducciones legitimas del nombre del libro. No se reemplazan en bloque.

## Resultado

- 200 entradas y los mismos IDs/duplicados; sin cambios de arabe ni traducciones.
- Diferencias de contador: 23 a 12. Diferencias textuales de referencia: 242 a 238.
- Sigue pendiente revisar los ocho casos de la tabla y el resto de referencias.
- Nuevo test de metadatos verifica count y reference mediante el modelo real.
- Informes mecanicos regenerados; sin prueba visual de dispositivo.
- No se declara terminado el saneamiento global del dataset.
