# Auditoria de Duas

Dataset: assets/data/duas_multilang.json. Total: 200.
SHA-256: e2644e406d92c023bdbf0040882ab2c585077a1e82109c6a77079d7f05ff5f4c

## Alcance y limites

No se ha modificado el dataset. Comparacion mecanica, no certificacion religiosa ni revision de fuentes externas.
Coincidir con ingles indica traduccion pendiente probable; nombres propios pueden coincidir legitimamente.
El arabe normalizado solo se usa para comparar. No elimina diferencias entre letras o hamzas.
Las referencias se comprueban por presencia y coherencia interna, no por autenticidad.
Los candidatos editoriales requieren lectura humana; no deben borrarse automaticamente.

## Hallazgos confirmados y precauciones

- 0 campos vacios: consultar detalle; actualmente son transliteraciones.
- 0 diferencias de contador por idioma. El modelo conserva el count localizado si existe (dua_model.dart, fromJson/getDua). No se asume que el valor comun sea correcto.
- 0 diferencias textuales de referencia; 0 cambian tambien la secuencia de numeros. Las otras pueden ser solo traducciones del nombre de la fuente. No son 0 errores religiosos confirmados.
- hisn_fasting_184 / en.translation: la expresion "the angels recite their prayers upon you" es parte del contenido, no una orden editorial. Falso positivo revisado; conservar.
- El test dua_dataset_smoke_test.dart solo exige campos no vacios y un minimo de entradas. No verifica el idioma real.
- DuaService acepta cualquier traduccion no vacia; por ello las copias inglesas se muestran como contenido localizado, sin activar fallback.
- Favoritos: dua_screen.dart y dua_category_detail_screen.dart usan dua.id. Borrar duplicados sin migracion puede ocultar favoritos guardados.
- Esta auditoria no detecta toda equivalencia semantica ni garantiza calidad en traducciones distintas del ingles.
- Los tests del script comparan con este informe como baseline. Regenerarlo actualiza el baseline: revisar el diff antes de aceptar nuevos hallazgos.

## Prioridad

1. Revisar y traducir las copias inglesas en espanol, contrastando arabe y fuente.
2. Completar el resto de idiomas por lotes revisados; no tratar campos poblados como traducciones verificadas.
3. Revisar contexto de duplicados. Conservar IDs hasta decidir aliases/migracion de favoritos.
4. Revisar manualmente sleep_4, food_5, mosque_5, protection_3 y protection_5; siguen intactos.

## Categorias (clave de la traduccion es)

- morning: 20
- night: 6
- sleep: 4
- Sueño: 1
- travel: 12
- food: 9
- Comida: 1
- sickness: 6
- protection: 8
- repentance: 4
- mosque: 4
- Mezquita: 1
- rain: 4
- stress: 15
- gratitude: 6
- after_prayer: 46
- wudu: 3
- hajj: 4
- parents: 4
- zikr: 13
- waking_up: 2
- clothing: 3
- home: 3
- witr: 1
- funeral_grief: 2
- weather_nature: 4
- fasting: 2
- social_manners: 8
- marriage_family: 2
- gatherings: 2

## Traducciones identicas al ingles

| Idioma | Cuerpos | Titulos |
| --- | ---: | ---: |
| es | 0 | 1 |
| fr | 0 | 0 |
| de | 0 | 0 |
| id | 0 | 4 |
| it | 0 | 1 |
| nl | 0 | 0 |
| pt | 0 | 2 |
| ru | 0 | 0 |
| tr | 0 | 0 |

## duplicateIds

Ninguno.

## exactArabic

morning_3 / protection_1
night_4 / repentance_4
food_3 / after_prayer_3
repentance_1 / hisn_morning_evening_80
hisn_after_salam_71 / hisn_morning_evening_76

## normalizedArabic

morning_3 / protection_1
night_4 / repentance_4
food_3 / after_prayer_3
repentance_1 / hisn_morning_evening_80
hisn_after_salam_71 / hisn_morning_evening_76

## equivalentEnglishCandidates

morning_3 / protection_1
night_4 / repentance_4
food_3 / after_prayer_3
after_prayer_4 / zikr_3

## Detalle de parejas con arabe normalizado coincidente

- morning_3: categoria night; referencia At-Tirmidhi 3604b; count 3.
- protection_1: categoria protection; referencia At-Tirmidhi 3604b; count 3.

- night_4: categoria night; referencia At-Tirmidhi 3513; count 1.
- repentance_4: categoria repentance; referencia At-Tirmidhi 3513; count 1.

- food_3: categoria food; referencia Sahih Muslim 2734a; count 1.
- after_prayer_3: categoria after_prayer; referencia Sahih Muslim 597a; count 33.

- repentance_1: categoria repentance; referencia Al-Bukhari 6306; count 1.
- hisn_morning_evening_80: categoria morning; referencia Hisn al-Muslim 79; count 1.

- hisn_after_salam_71: categoria after_prayer; referencia Hisn al-Muslim 71; count 1.
- hisn_morning_evening_76: categoria morning; referencia Hisn al-Muslim 75; count 1.

## IDs pendientes de revision: es

### translation

Ninguno.

### title

repentance_3

## IDs pendientes de revision: fr

### translation

Ninguno.

### title

Ninguno.

## IDs pendientes de revision: de

### translation

Ninguno.

### title

Ninguno.

## IDs pendientes de revision: id

### translation

Ninguno.

### title

repentance_3, after_prayer_2, after_prayer_3, zikr_8

## IDs pendientes de revision: it

### translation

Ninguno.

### title

zikr_7

## IDs pendientes de revision: nl

### translation

Ninguno.

### title

Ninguno.

## IDs pendientes de revision: pt

### translation

Ninguno.

### title

repentance_3, zikr_7

## IDs pendientes de revision: ru

### translation

Ninguno.

### title

Ninguno.

## IDs pendientes de revision: tr

### translation

Ninguno.

### title

Ninguno.

## missing (0)

```json
[]
```

## inconsistent (0)

```json
[]
```

## editorialCandidates (2)

```json
[
  {
    "id": "sickness_5",
    "field": "en.translation",
    "text": "In the name of Allah I recite this ruqyah for you against everything that harms you, against the evil of every soul or envious eye. May Allah heal you. In the name of Allah I recite this ruqyah for you."
  },
  {
    "id": "hisn_fasting_184",
    "field": "en.translation",
    "text": "With you, those who are fasting have broken their fast, you have fed those who are righteous, and the angels recite their prayers upon you."
  }
]
```
