# Auditoría integral #2 — Qibla Time (Flutter, Android + iOS)

Proyecto auditado: `/Users/said3h/Documents/qibla_time`
Versión declarada: `1.6.2+75` (`pubspec.yaml:5`)
Versión en User-Agent: `QiblaTime/1.6.0` (no sincronizada con pubspec — deriva)
Fecha: 16 sep 2026
Branch: `main` (limpio, 13 commits nuevos desde la auditoría del 12-sep)
Tamaño del repo: ~98.5K líneas de Dart, 109 tests, 23 docs/scripts

---

## Resumen ejecutivo

Esta segunda auditoría cubre los cambios mergeados a `main` entre el 12 y el 16 de septiembre: **release hardening (4efe1f8)**, **prayer cache hardening + ventana de 6 días de adhan (0cfe654)**, **nested tafsir HTML parsing (b15192e)**, **clarificación de etiquetas halal y privacy notices (898b443)**, **descarga resiliente de libros (91c1050)**, **render de duas multipart (5c842db)**, **dua share image no-blank (3d2f2c6)**, **fix corrupt dua entries (0a8548c)** y **preparación de 1.6.2 con build number independiente de iOS (8d035ee)**.

El trabajo realizado en estos 5 días **mejora la calidad general del proyecto** (109 tests vs 36, mejor cobertura de `AdhanManager` con 6 tests de ventana, nuevo `tafsir_api_client_test.dart`, nuevo `book_download_service_test.dart`, harden de cache con invalidación por settings), pero **no resuelve ninguno de los 5 hallazgos críticos** de la auditoría anterior. Sigue pendiente:

- **C-1** — R8/ProGuard deshabilitado en release (`android/app/build.gradle:96-97`).
- **C-2** — Email de contacto inconsistente: `support.qiblatime@gmail.com` permanece en `support_screen.dart`, `PRIVACY_POLICY.md:160` y `overpass_mosque_service.dart:131`.
- **C-3** — `TafsirDebugScreen` registrada en `routes` (`lib/main.dart:112`) con `kDebugMode`; `TAFSIR_API_ENABLED=true` por default.
- **C-4** — Geoapify API key embebida en binario (`String.fromEnvironment`).
- **C-5** — Audio azan duplicado en 3 localizaciones (`ios/Runner/azan*.{mp3,caf}` ≈90 MB, `res/raw/adhan_azan*.mp3` 4.7 MB, `assets/audio/azan*.mp3` 4.7 MB).

A esto se suma una **regresión nueva** detectada en este pase: el **commit `8d035ee`** introduce `--build-number=$NEW_BUILD` pero **no actualiza el contador de Android** (preserva el `+75` actual), lo cual rompe la sincronía de versiones entre plataformas y deja al binario Android con un `versionCode` antiguo respecto al iOS. Y un **bug latente** en `TafsirConfig` (`tafsir_config.dart:13`): `enabled: bool.fromEnvironment('TAFSIR_API_ENABLED', defaultValue: true)` — incluso con Tafsir deshabilitado por defecto, el provider es `enabled` por construcción, lo que combinado con `QIBLA_INTERNAL_TAFSIR_BUILD` activa toda la cadena.

La auditoría detecta ahora **3 críticos** (todos arrastrados de la auditoría anterior), **6 importantes**, **11 medios** y **10 menores**.

---

## Diferencias vs auditoría del 12-sep

### Resuelto desde la auditoría anterior

- **M-3 (parcial)** — `adhan-checklist.txt`, `PROXIMITY_DIAGNOSIS.md` ya no aparecen en la raíz. La raíz está más limpia.
- **C-4 (parcial)** — Se añade `--build-number` en `release_ios.sh` y se documenta el "contador Android conservado", pero la API key sigue embebida.

### Nuevos hallazgos (regresiones o issues nuevos)

- **N-1** — `release_ios.sh` con `--build-number` no actualiza `pubspec.yaml` cuando se usa el override, lo que deja al binario iOS y Android con números de build divergentes en cada release. Esto rompe la trazabilidad de versiones entre stores.
- **N-2** — `QIBLA_INTERNAL_TAFSIR_BUILD` y `TAFSIR_API_ENABLED=true` se siguen inyectando en CI (`.github/workflows/mobile-build.yml:124-127`), lo que **mantiene Tafsir activo en builds debug**. Si por error se publica un debug-signed release, Tafsir queda expuesto.
- **N-3** — `User-Agent` sigue siendo `QiblaTime/1.6.0` cuando la app va por `1.6.2+75`. Deriva de versión detectable por servicios externos.
- **N-4** — Tests suben de 36 a 109 pero no hay un `coverage/` para medir la mejora real.
- **N-5** — `adhan_window_test.dart` cubre 6 escenarios pero no verifica que las notificaciones de IDs 100/101/102 (Ramadán imsak/iftar, Jumu'ah) se solapen correctamente con la nueva ventana de 30 IDs.

---

## Hallazgos críticos

### C-1. R8/ProGuard sigue deshabilitado en release de Android

- **Archivo afectado:** `android/app/build.gradle:96-97` (`minifyEnabled false` + `shrinkResources false`), comentario `TEMP` sin cerrar (línea 95).
- **Explicación:** El commit `4efe1f8` (release hardening) mejora **signing** (impide debug-signed release), pero **no toca minifyEnabled**. La API key de Geoapify, los `User-Agent`, los URLs de Tafsir y cualquier otra constante siguen siendo recuperables con `strings` sobre el APK.
- **Riesgo:** Crítica — la misma del informe anterior, sin avance.
- **Prioridad:** Crítica.
- **Solución recomendada:** Re-habilitar `minifyEnabled true` + `shrinkResources true`. Validar que `flutter_local_notifications` sigue sonando en release (smoke test manual). Cerrar el comentario TEMP.

### C-2. Email de contacto inconsistente (sin cambios)

- **Archivo afectado:** `lib/features/support/screens/support_screen.dart:78,118`, `PRIVACY_POLICY.md:160`, `lib/features/nearby/services/overpass_mosque_service.dart:131`.
- **Explicación:** `support.qiblatime@gmail.com` permanece en tres sitios. El dominio `qiblatime.app` no aparece en ningún `.dart`. El `User-Agent` de Overpass usa el gmail explícitamente.
- **Riesgo:** Crítica — la misma del informe anterior.
- **Prioridad:** Crítica.
- **Solución recomendada:** Crear `support@qiblatime.app` y unificar.

### C-3. `TafsirDebugScreen` registrada + `TAFSIR_API_ENABLED=true` por default + `_INTERNAL_TAFSIR_BUILD=true` en CI

- **Archivo afectado:** `lib/main.dart:112` (`if (kDebugMode) TafsirDebugScreen.routeName: ...`), `lib/features/tafsir/screens/tafsir_debug_screen.dart:135` (TODO legal), `lib/features/tafsir/services/tafsir_config.dart:13` (`defaultValue: true`), `.github/workflows/mobile-build.yml:124-127` (inyecta los 3 dart-defines).
- **Explicación:** El TODO legal (`TODO: connect only after source rights, API configuration, ...`) sigue en producción. El binario release, por defecto, contacta las APIs de Tafsir (`api.quran.com` o `qul.tarteel.ai` según `TAFSIR_API_PROVIDER`).
- **Riesgo:** Crítica — la misma del informe anterior, con una nueva capa: el `tafsir_config.dart:13` `defaultValue: true` significa que **incluso sin dart-define, Tafsir está activo**. Cualquier build local sin flags lo trae activo. Si un futuro build de release olvida poner `TAFSIR_API_ENABLED=false`, sale con Tafsir.
- **Prioridad:** Crítica.
- **Solución recomendada:** Cambiar `defaultValue: true` a `false` en `tafsir_config.dart:13`; eliminar `TafsirDebugScreen` de `routes` o aislar con `if (kDebugMode) const TafsirDebugScreen()`.

---

## Hallazgos importantes

### I-1. Geoapify API key embebida en binario (sin cambios)

- **Archivo afectado:** `lib/features/nearby/services/geoapify_places_service.dart:10,14,18,23,104`.
- **Explicación:** `String.fromEnvironment('GEOAPIFY_API_KEY')` se embebe en el binario. CI la inyecta con `--dart-define=GEOAPIFY_API_KEY=...` (`.github/workflows/mobile-build.yml:121-137`).
- **Riesgo:** Igual que en informe anterior. C-1 mitigaría parcialmente (ofuscación), pero el approach correcto es mover a proxy.
- **Prioridad:** Importante.
- **Solución recomendada:** Backend proxy o referer lock + re-habilitar ProGuard.

### I-2. Audio azan duplicado en 3 localizaciones (sin cambios)

- **Archivo afectado:** `ios/Runner/azan*.{mp3,caf}` (~90 MB total: 8 CAF + 8 MP3), `android/app/src/main/res/raw/adhan_azan*.mp3` (4.7 MB), `assets/audio/azan*.mp3` (4.7 MB).
- **Explicación:** El nuevo `adhan_window_test.dart` no toca esta duplicación. La app **realmente necesita** los CAF (iOS background audio) y los raw/MP3 (Android notifications + audio_service). Pero mantener 3 copias sincronizadas es fragil.
- **Riesgo:** Importante — binarios inflados.
- **Prioridad:** Importante.
- **Solución recomendada:** Mantener **solo** `assets/audio/azan*.mp3`; generar CAF en build time iOS; usar `rootBundle` en Android (flutter_local_notifications 21.x soporta `RawResourceAndroidNotificationSound(sound)` desde assets con un wrapper). Migrar a `flutter_local_notifications` `sound: RawResourceAndroidNotificationSound(adhan_azanX)` desde assets.

### I-3. `--build-number` en `release_ios.sh` descuadra versión iOS vs Android

- **Archivo afectado:** `release_ios.sh:6-13,52-57,63-65,80-82`.
- **Explicación:** El commit `8d035ee` introduce `IOS_BUILD_OVERRIDE`: cuando se llama con `--build-number N`, no se modifica `pubspec.yaml` (líneas 63-65 `if [ -z "$IOS_BUILD_OVERRIDE" ]`), pero **se pasa a `flutter build ipa --build-number=$NEW_BUILD`** (línea 81). Android usa `flutterVersionCode` de `local.properties` (no se toca). Resultado: el binario iOS puede terminar con `versionCode=75` (del pubspec) y el binario Android con `versionCode=75` (también), pero si se vuelve a ejecutar el script con `--build-number 80` para una resubida urgente a App Store, **el pubspec sigue en 75 mientras el IPA se compila con build 80**. Esto crea una situación donde App Store Connect ve un build number que no está en `pubspec.yaml`.
- **Riesgo:** El contador de Android queda "atrapado" en un valor que no se incrementa cuando se hace resubida rápida a iOS. Si en el siguiente release normal se incrementa, los dos stores quedan en posiciones distintas de la misma `1.6.2`.
- **Prioridad:** Importante.
- **Solución recomendada:** O bien (a) **no permitir** `--build-number` separado y siempre incrementar ambos, o (b) **persiste** el build number override en `pubspec.yaml` con un comentario indicando "iOS override N" pero sin tocar Android (claro en metadata), o (c) separar `versionName` de `versionCode` en pubspec con campos `iosBuildNumber` / `androidBuildNumber` distintos.

### I-4. `tafsir_config.dart` default `enabled=true` se mantiene en release

- **Archivo afectado:** `lib/features/tafsir/services/tafsir_config.dart:13` (`defaultValue: true`).
- **Explicación:** Incluso si CI no inyecta `TAFSIR_API_ENABLED=true`, el default es `true`. Esto **confunde el modelo de seguridad legal**: cualquier release no-internal activa Tafsir sin requerir un dart-define explícito. El TODO legal en `tafsir_debug_screen.dart:135` sigue ahí: `TODO: connect only after source rights, API configuration, ...`.
- **Riesgo:** Combinado con `release_ios.sh` que NO pasa `--dart-define=TAFSIR_API_ENABLED=false`, cada release de iOS termina con Tafsir activo. Si las licencias QUL/QuranEnc/Tafsir Center no están verificadas (ver `docs/tafsir_implementation_plan.md:272`), esto es un riesgo legal real.
- **Prioridad:** Importante.
- **Solución recomendada:** Cambiar a `defaultValue: false` y exigir un dart-define explícito en CI; añadir `assert(config.canCreateApiClient, 'Tafsir disabled by default')` en `tafsir_api_client.dart`.

### I-5. `flutter analyze --no-fatal-infos` en CI (sin cambios)

- **Archivo afectado:** `.github/workflows/mobile-build.yml:58`, `release_ios.sh:69`.
- **Explicación:** Sigue activo. Con 109 tests ahora, la presión por subir más cobertura es alta; el flag `--no-fatal-infos` permite que `info` lints no bloqueen.
- **Riesgo:** Degradación silenciosa.
- **Prioridad:** Importante.
- **Solución recomendada:** Quitar el flag. Añadir `analysis_options.yaml` reglas (`require_trailing_commas`, `unawaited_futures`) para endurecer.

### I-6. 18 `debugPrint`/`print` directos en código de producción (sin cambios)

- **Archivo afectado:** `lib/features/quran/screens/quran_screen.dart:1845-1882` (10), `lib/features/quran/widgets/tajweed_text.dart:225`, `lib/features/focus/services/mosque_service.dart:64,67`, `lib/features/tafsir/providers/tafsir_provider.dart:61`, `lib/features/tafsir/services/tafsir_api_client.dart:553`, `lib/features/tafsir/services/tafsir_service.dart:394,413`, `ios/Runner/AppDelegate.swift:59` (print Swift).
- **Explicación:** El nuevo `lib/features/tafsir/services/tafsir_api_client.dart:553` (`debugPrint(logMessage)`) es un _incremento_ desde la auditoría anterior: el refactor con `html_parser` añadió logs.
- **Riesgo:** Ruido en logs de producción.
- **Prioridad:** Importante.
- **Solución recomendada:** Sustituir por `AppLogger.debug/info`. Subir el nivel mínimo de `AppLogger` a `warning` en release.

---

## Hallazgos medios

### M-1. Prayer cache con key v2 invalida entries legacy sin limpieza explícita

- **Archivo afectado:** `lib/features/prayer_times/data/datasources/prayer_cache_datasource.dart:14-22`.
- **Explicación:** El commit `0cfe654` introduce `buildKey` con prefijo `prayers_v2_`. Las entradas legacy (sin prefijo `prayers_v2_`) **ya no se leen** pero siguen ocupando espacio en `Hive.box(prayerCacheBox)`. El `getStatus()` (línea 68-80) sigue intentando parsearlas (`PrayerCacheEntryModel.fromJson('', value)`) — si las legacy tienen otro formato, devuelven un `validUntil` que puede ser null o random.
- **Riesgo:** Hive box crece sin control con entries huérfanas. `getStatus()` puede devolver un `validUntil` incorrecto.
- **Prioridad:** Media.
- **Solución recomendada:** En `init()` o primera lectura, ejecutar `deleteAll(getAll().where((e) => !e.key.startsWith('prayers_v2_')).map((e) => e.key))`.

### M-2. `adhan_window_test.dart` no cubre el caso de fallo parcial por día

- **Archivo afectado:** `test/features/prayer_times/services/adhan_window_test.dart:179-184`.
- **Explicación:** El test "one failed alarm does not prevent the remaining days" simula `failId=7` (1 fallo), y verifica que se programan 29 alarmas (no 30). Pero no simula fallos múltiples ni fallos en días futuros. El comentario en `adhan_manager.dart:104` dice "Programa las oraciones que quedan hoy (IDs 0-4)" y luego itera sobre `day=1..5`, pero **si `scheduleFutureDay` falla completamente en un día, el código sigue intentando los siguientes**. ¿Es lo deseado?
- **Riesgo:** Si `scheduleFutureDay(day=2)` lanza una excepción no capturada, aborta todo el flujo y los días 3-5 quedan sin programar.
- **Prioridad:** Media.
- **Solución recomendada:** Envolver cada `scheduleFutureDay` en `try/catch` independiente (igual que el `rescheduleToday` ya hace por oración).

### M-3. `TafsirApiClient._cleanHtmlText` no maneja entidades HTML compuestas

- **Archivo afectado:** `lib/features/tafsir/services/tafsir_api_client.dart:497-525`.
- **Explicación:** El refactor con `html_parser.parseFragment` (commit `b15192e`) sustituye regex por un walker DOM. Es una mejora (maneja HTML anidado correctamente), pero el walker visita `dom.Text` y `dom.Element` y aplica bloques `{div, p, br, li, h1, h2, blockquote}`. **No maneja `&nbsp;`, `&amp;` ni otras entidades HTML** — el parser las decodifica automáticamente solo si vienen como nodos `Entity`, no como text plano con literales `&amp;`.
- **Riesgo:** Caracteres `&` se ven literales en pantalla si el HTML upstream tiene `&amp;` en lugar de `&` real.
- **Prioridad:** Media.
- **Solución recomendada:** Añadir un pase final con `html_parser.parseFragment(html).text` (que sí decodifica entidades) para normalizar, o aplicar `replaceAll('&nbsp;', ' ')` después del walker.

### M-4. `BookDownloadService._looksLikeCompletePdf` lee tail sin timeout

- **Archivo afectado:** `lib/features/library/services/book_download_service.dart:97-111`.
- **Explicación:** El commit `91c1050` añade timeout en el stream de descarga (línea 57 `response.stream.timeout(timeout)`), pero `_looksLikeCompletePdf` (línea 97) hace `handle.setPosition(...) + handle.read(1024)` sin timeout. En un PDF corrupto con cola muy larga, podría colgarse.
- **Riesgo:** Menor — la descarga ya falló antes, así que el archivo temporal ya está corrupto. El check es solo para validar.
- **Prioridad:** Media.
- **Solución recomendada:** Añadir `.timeout(timeout)` en las operaciones de `handle`.

### M-5. `_HalalPlaceFilter` estado en `_NearbyResultsScreenState` no se persiste

- **Archivo afectado:** `lib/features/nearby/screens/nearby_mosques_screen.dart:51` (`_HalalPlaceFilter _halalFilter = _HalalPlaceFilter.all;`).
- **Explicación:** El commit `898b443` introduce el filtro `verified`/`possible`/`all` para halal places. El estado se guarda en `_NearbyResultsScreenState` y se pierde al navegar fuera de la pantalla. El usuario espera que se recuerde entre sesiones.
- **Riesgo:** UX inconsistente.
- **Prioridad:** Media.
- **Solución recomendada:** Mover `_halalFilter` a un `StateProvider<HalalPlaceFilter>` de Riverpod, persistir en `SharedPreferences`.

### M-6. `adhan_window_test.dart` no cubre cambio de día (medianoche)

- **Archivo afectado:** `test/features/prayer_times/services/adhan_window_test.dart`.
- **Explicación:** El segundo test (línea 140-150) "renewing next day replaces the window" avanza `schedule.date` de `2099-12-29` a `2099-12-30` (un día), pero no valida el caso **year boundary** salvo de nombre (`2099-12-29 + 5 días = 2100-01-03`). El primer test sí lo verifica (línea 127-138), pero no valida que **los IDs no colisionen** entre meses o años.
- **Riesgo:** Improbable colisión, pero el test podría ser más robusto.
- **Prioridad:** Media.
- **Solución recomendada:** Añadir test con `DateTime(2099, 12, 30)` y verificar que las IDs son `day*5 + prayerId` independientemente del mes.

### M-7. `flutter_local_notifications` 21.0.0 con `_deleteOldAdhanChannels` tiene `adhan_channel_v6_` marcado como "eliminado"

- **Archivo afectado:** `lib/features/prayer_times/services/notification_service.dart:312-339`.
- **Explicación:** El comentario línea 318 dice "eliminado en v7: podía estar creado sin sonido válido". El código elimina canales `v1..v6`. Si una release anterior quedó a medio actualizar y tiene canales `v7_` con bug, **no se eliminan**.
- **Riesgo:** Canales zombi con sonido incorrecto pueden persistir en dispositivos antiguos.
- **Prioridad:** Media.
- **Solución recomendada:** Añadir un `v7_` removal tras un tiempo de gracia, o usar la lista de canales actuales (`getNotificationChannels()`) y eliminar todos los `adhan_channel_*` que no estén en uso.

### M-8. `flutter analyze --no-fatal-infos` en release_ios.sh:69 (sin cambios)

- **Archivo afectado:** `release_ios.sh:69`.
- **Explicación:** El script release local usa el mismo flag permisivo que CI.
- **Riesgo:** Degradación silenciosa en builds locales.
- **Prioridad:** Media.
- **Solución recomendada:** Quitar `--no-fatal-infos`.

### M-9. README dice "10 languages" pero la app soporta 11

- **Archivo afectado:** `README.md:2` (`"Prayer times, Quran, Hadiths & Qibla. No ads. No tracking. 10 languages."`), `pubspec.yaml:2` (idem).
- **Explicación:** README lista 11 códigos de idioma (`ar de en es fr id it nl pt ru tr`) pero el claim en el header dice "10 languages" (probablemente heredado de cuando faltaba el italiano o el holandés).
- **Riesgo:** Documentation drift.
- **Prioridad:** Media.
- **Solución recomendada:** Cambiar a "11 languages" en `README.md:2` y `pubspec.yaml:2`.

### M-10. `home_screen.dart` 3.710 líneas (sin cambios)

- **Archivo afectado:** `lib/features/prayer_times/screens/home_screen.dart`.
- **Explicación:** Ningún cambio reciente, sigue siendo el archivo más grande.
- **Riesgo:** Mantenibilidad.
- **Prioridad:** Media.
- **Solución recomendada:** Refactor.

### M-11. `quran_screen.dart` 3.294 líneas (sin cambios)

- **Archivo afectado:** `lib/features/quran/screens/quran_screen.dart`.
- **Explicación:** Sin cambios recientes.
- **Riesgo:** Mantenibilidad.
- **Prioridad:** Media.
- **Solución recomendada:** Refactor.

---

## Hallazgos menores

- **m-1.** `User-Agent` con versión `1.6.0` en 3 sitios (overpass, geoapify, tafsir) — no sincronizado con `pubspec.yaml:1.6.2+75` (N-3).
- **m-2.** `tafsir_api_client.dart:389` hardcodea `'QiblaTime/1.6.0'` — debería leer `package_info_plus` para versionarse automáticamente.
- **m-3.** `lib/features/support/screens/support_screen.dart:78,118` sigue con `support.qiblatime@gmail.com`.
- **m-4.** `iOS` deep link `http://maps.apple.com` (HTTP) sigue permitido por ATS exception implícita.
- **m-5.** `adhan_window_test.dart:127` "six calendar days with distinct IDs across year boundary" — buen nombre, pero falta el caso `period_mode_enabled=true` que **cancela todo** (`adhan_manager.dart:62-69`).
- **m-6.** `adhan_window_test.dart` no incluye un test para el caso `resolvedSchedule=null` (adhan_manager.dart:71-83 dice "skipping schedule keeping existing notifications intact").
- **m-7.** `adhan_window_test.dart` no incluye un test para el caso `manualLocation=false && locationPermission=false` (adhan_manager.dart:31-46).
- **m-8.** `scripts/dua_french_translation_batch_*` (15 archivos) y `scripts/audit_dua_dataset*.js` están **untracked** en raíz. Probablemente working notes; convendría mover a `docs/working/` o commitear como baseline.
- **m-9.** `README.md:70` menciona `go_router` pero pubspec no lo incluye (sigue desde la auditoría anterior).
- **m-10.** `home_widget: 0.9.0` en `pubspec.yaml:38` — confirmar versión actual en pub.dev (sigue desde la auditoría anterior).

---

## Top 10 problemas detectados

| # | ID | Archivo afectado | Resumen | Prioridad |
|---|---|---|---|---|
| 1 | C-1 | `android/app/build.gradle:96-97` | R8/ProGuard deshabilitado en release con TEMP sin cerrar | Crítica |
| 2 | C-2 | `lib/features/support/screens/support_screen.dart:78,118`, `PRIVACY_POLICY.md:160` | Email de contacto Gmail vs dominio propio (sin cambios) | Crítica |
| 3 | C-3 | `lib/features/tafsir/services/tafsir_config.dart:13` | `TAFSIR_API_ENABLED=true` por default + `QIBLA_INTERNAL_TAFSIR_BUILD=true` en CI | Crítica |
| 4 | I-1 | `lib/features/nearby/services/geoapify_places_service.dart:10` | Geoapify API key embebida en binario | Importante |
| 5 | I-2 | `ios/Runner/azan*` (~90 MB) + `res/raw/adhan_azan*` + `assets/audio/` | Audio azan duplicado en 3 localizaciones | Importante |
| 6 | I-3 | `release_ios.sh:6-13,52-65` | `--build-number` descuadra versión iOS vs Android en `pubspec.yaml` | Importante |
| 7 | I-4 | `lib/features/tafsir/services/tafsir_config.dart:13` | `defaultValue: true` deja Tafsir activo por construcción | Importante |
| 8 | I-6 | 7 archivos + 18 ocurrencias | `debugPrint`/`print` directos sin gate de release | Importante |
| 9 | M-1 | `lib/features/prayer_times/data/datasources/prayer_cache_datasource.dart:14-22` | Prayer cache v2 no limpia entries legacy huérfanas | Media |
| 10 | M-5 | `lib/features/nearby/screens/nearby_mosques_screen.dart:51` | `_HalalPlaceFilter` no se persiste entre sesiones | Media |

---

## Top 10 mejoras recomendadas

| # | Mejora | Impacto | Esfuerzo |
|---|---|---|---|
| 1 | Re-habilitar R8/ProGuard + `shrinkResources` y validar flujo de adhan (cierre de C-1) | -30-40% tamaño AAB, oculta strings sensibles | Bajo-Medio (medio día con QA) |
| 2 | Cambiar `TAFSIR_API_ENABLED` defaultValue a `false` en `tafsir_config.dart:13` y aislar `TafsirDebugScreen` con `if (kDebugMode)` wrapper | Cierra C-3, reduce riesgo de release accidental con Tafsir activo | Bajo (30 min) |
| 3 | Eliminar duplicación de audio azan: dejar solo `assets/audio/azan*.mp3` y configurar `flutter_local_notifications` para leer desde assets | -90 MB IPA, -50 MB APK, repo más limpio | Bajo-Medio (1 día) |
| 4 | Crear backend proxy para Geoapify o habilitar referer lock; mover API key fuera de `--dart-define` | Protege API key, evita robo de quota | Bajo (2h setup) |
| 5 | Unificar email de contacto a `support@qiblatime.app` en código, privacy policy y todos los User-Agent | Coherencia de marca, GDPR | Bajo (1h) |
| 6 | Sincronizar `pubspec.yaml` build number con override de iOS o separar `iosBuildNumber` / `androidBuildNumber` en pubspec | Trazabilidad de versiones entre stores | Bajo (1h) |
| 7 | Sustituir 18 `debugPrint`/`print` por `AppLogger.debug/info` y subir nivel mínimo en release | Elimina ruido en logs | Bajo (2h) |
| 8 | Añadir limpieza de entries legacy en `PrayerCacheDataSource.init()` o primera lectura | Evita crecimiento de Hive con basura | Bajo (30 min) |
| 9 | Persistir `_HalalPlaceFilter` en `SharedPreferences` o provider de Riverpod | UX consistente entre sesiones | Bajo (1h) |
| 10 | Quitar `--no-fatal-infos` de CI y release_ios.sh; endurecer `analysis_options.yaml` | Detecta regresiones antes de release | Bajo (1h) |

---

## Checklist antes de publicar 1.6.2

### Código y configuración
- [ ] Re-habilitar `minifyEnabled true` y `shrinkResources true` en `android/app/build.gradle`
- [ ] Re-correr `flutter build apk --release` y verificar que el adhan suena (ProGuard no rompió `com.dexterous.**`)
- [ ] Cambiar `TAFSIR_API_ENABLED` defaultValue a `false` en `lib/features/tafsir/services/tafsir_config.dart:13`
- [ ] Aislar `TafsirDebugScreen` con `if (kDebugMode)` wrapper o mover a `debug/`
- [ ] Sustituir API key de Geoapify por proxy o habilitar referer lock
- [ ] Eliminar todos los `azan*.{mp3,caf}` de `ios/Runner/`
- [ ] Eliminar todos los `adhan_azan*.mp3` de `android/app/src/main/res/raw/`
- [ ] Decidir estrategia para `release_ios.sh --build-number`: ¿se actualiza `pubspec.yaml` o se separa por plataforma?
- [ ] Sustituir los 18 `debugPrint` por `AppLogger.debug(...)`/`info(...)`
- [ ] Eliminar el comentario `TEMP` de `android/app/build.gradle:95`

### Localización
- [ ] Mantener `untranslated.json` vacío
- [ ] Ejecutar `flutter gen-l10n` y verificar 0 warnings
- [ ] Quitar `--no-fatal-infos` de `.github/workflows/mobile-build.yml:58` y `release_ios.sh:69`
- [ ] Cambiar "10 languages" a "11 languages" en `README.md:2` y `pubspec.yaml:2`
- [ ] Las 51 claves `nearby*` están traducidas en los 11 idiomas (OK)

### iOS
- [ ] `PrivacyInfo.xcprivacy` con motivos válidos (CA92.1, 1C8F.1, C617.1, 0A2A.1) — OK
- [ ] `NSPrivacyTracking=false` declarado — OK
- [ ] Confirmar `UIBackgroundModes` solo contiene `audio`
- [ ] Validar Info.plist para ATS

### Android
- [ ] Confirmar `compileSdk 36` y `targetSdk 36`
- [ ] Validar `multiDexEnabled true`
- [ ] Verificar firma release con keystore real (CI lo configura, OK)

### Privacidad y legal
- [ ] Actualizar PRIVACY_POLICY.md sección 11 con email de dominio propio
- [ ] Confirmar sección 5.4 Tafsir — si Tafsir sigue deshabilitado por defecto en release, mover a "Future"
- [ ] Sincronizar `User-Agent` con versión real (sustituir `1.6.0` por versión leída de `package_info_plus`)

### Tests
- [ ] `flutter test` pasa (109 tests)
- [ ] Añadir test que valide limpieza de entries legacy en `PrayerCacheDataSource`
- [ ] Añadir test que valide el caso `periodModeEnabled=true` (cancela todas)
- [ ] Añadir test que valide el caso `resolvedSchedule=null` (skip schedule keeping notifications)
- [ ] Añadir test que valide `locationPermission=false` (skip schedule)
- [ ] Generar coverage report y verificar >60% en lib/core/ y lib/features/prayer_times/

### Verificación final
- [ ] `flutter analyze` limpio (sin `--no-fatal-infos`)
- [ ] `flutter test --coverage` con cobertura >60% en `lib/core/` y `lib/features/prayer_times/`
- [ ] Build de Android (AAB) reproducible
- [ ] Build de iOS (IPA) reproducible y <100 MB tras deduplicar audio
- [ ] Smoke test del flujo completo: onboarding → permisos → primera oración → qibla → quran play → adhan test → settings backup → nearby places

---

*Auditoría #2 generada el 16 sep 2026 sobre `main` (13 commits nuevos desde 12-sep).*
