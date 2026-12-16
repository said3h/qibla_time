# Duas con partes: sickness_4

Fecha: 2026-09-13. Sin commit ni push.

## Fuente y datos

Se adopta la formula de https://sunnah.com/muslim:2202: Bismillah tres
veces, seguido de refugio en Allah y Su poder siete veces. Se restaura
el final wa uhadhiru (y lo que temo). Se reemplaza la referencia erronea
Abu Dawud 3894. No se mezclan variantes de distintas fuentes.
La narracion tambien indica colocar la mano donde duele; esta instruccion
no se introduce en el cuerpo recitado. No se pretende reproducir todas
las instrucciones contextuales del hadith mediante este widget.

Se conserva sickness_4 y el total de 200 Duas. Se alinean las 11 traducciones
con la version escogida y se corrige el titulo neerlandes que mezclaba ingles.
Son traducciones propias, no oficiales ni certificadas. Revision independiente
religiosa y linguistica recomendada antes de publicar contenido religioso.

## Formato opcional

translations.<locale>.parts es una lista ordenada de objetos con arabicText,
transliteration, translation y count. En esta entrada los counts son 3 y 7.
Los campos historicos de texto siguen conteniendo el texto completo unido
por parrafos para busqueda y consumidores existentes. Count global queda
neutro en 1; la UI no lo muestra si hay partes.

DuaPart se carga en DuaTranslation y Dua, con lista vacia por defecto.
getDua, toDua, fallback y copyWithTranslation conservan las partes.
No cambia el contrato de las otras 199 entradas, ni IDs/favoritos.

## UI y compartir

DuaPartsContent se usa en lista principal y pantalla de categoria. Cada parte
presenta su etiqueta localizada de repeticiones y su texto, sin contador global.
En arabe no duplica transliteracion/traduccion. Usa colores y estilos del tema.

DuaShareService conserva las repeticiones (x3/x7, simbolo multiplicacion)
junto a cada parte tanto en los datos de imagen como en texto. Los campos
del dataset no contienen instrucciones editoriales. Las opciones de compartir
solo arabe o solo traduccion se conservan. Hadith/Quran no se modifican.

## Validacion y limites

Tests de los 11 idiomas, orden, counts, correspondencia de campos, fallback,
compatibilidad sin parts, copyWithTranslation y exportacion por idioma.
Widget tests en 320x640, espanol/arabe y temas claro/oscuro. No se ha probado
en dispositivo ni exportado una imagen real; las pruebas de compartir revisan
los datos entregados al generador, no la hoja nativa de iOS/Android.

Los informes generales se regeneran; el auditor mecanico antiguo no revisa
parts, cubierto de momento por los tests especificos de esta implementacion.
