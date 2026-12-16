# Duas de enfermedad: revision de sickness_4 y sickness_5

Fecha: 2026-09-13. Sin commit ni push.

## sickness_5: correccion aplicada

Fuente: https://sunnah.com/muslim:2186.
Se restaura el final arabe Allahu yashfika, bismillahi arqika; se alinea
transliteracion y las 11 traducciones, conservando ambas menciones a la
ruqyah. Se sustituye el titulo injustificadamente especifico de dolor de
cabeza por ruqyah para una persona enferma. Tambien desaparece la corrupcion
italiana inviAllahso y la traduccion neerlandesa que cambiaba el destinatario.

Count aleman 3 se neutraliza a 1, igual que los otros idiomas: la fuente
citada no fija tres repeticiones. Count 1 es el valor neutro del dataset,
no una afirmacion de que la fuente prohiba o prescriba repetir una sola vez.
Las tarjetas solo muestran contador cuando count > 1. No se cambia logica.
Se conserva reference Muslim 2186, categorias, tags, tiempos e ID.

Las traducciones son propias del significado arabe, no oficiales ni
certificadas. Requieren revision linguistica/religiosa independiente.

## sickness_4: revisada, NO resuelta

https://sunnah.com/abudawud:3894 trata de una herida y tres soplos; no contiene
la formula local. https://sunnah.com/muslim:2202 contiene Bismillah tres
veces y luego refugio en Allah y Su poder siete veces, con el final que
siento y temo. El texto local tiene otra formulacion (bi-izzati) y omite
el final. No basta con cambiar su referencia a Muslim y count a 7.

Se deja INTACTA para no introducir una nueva prescripcion incorrecta.
Hace falta un bloque especifico de soporte de partes: Bismillah con count 3
y la formula siguiente con count 7; cada una debe tener arabe, transliteracion
y traduccion. La UI y el modelo actuales solo admiten un contador global.
No se introducen instrucciones en el cuerpo ni se repite artificialmente
todo el texto para simular los contadores. La referencia incorrecta local
sigue siendo un pendiente de publicacion, no se considera validada.

## Alcance y validacion

Solo sickness_5 cambia en el dataset; 200 entradas, IDs intactos.
Nuevo test de modelo para las 11 traducciones y el final restaurado.
Informes mecanicos regenerados. Sin prueba visual en dispositivo.
Otros bloques y entradas protegidas no se modifican.

Resultado: 60 tests Flutter de Support y 4 tests Node pasan; analyze sin
incidencias, jq devuelve 200 y git diff --check sin errores.
El escaner editorial detecta I recite en sickness_5/en: falso positivo
revisado, es traduccion de arqika dentro de la suplica, no una instruccion.
