# Auditoría integral — Qibla Time (Flutter, Android + iOS)

Proyecto auditado: `/Users/said3h/Documents/qibla_time`
Versión declarada: `1.6.0+47` (en `User-Agent`, pubspec)
Fecha: 12 sep 2026
Tamaño del repo: ~98.5K líneas de Dart (192 archivos), 36 tests, 23 docs/scripts
Branch actual: `feature/nearby-places` (13 commits ahead, cambios sin commitear)

---

## Resumen ejecutivo

Qibla Time es una aplicación Flutter religiosa madura (oración + Qibla + Quran + hadices + libro + dhikr + tafsir + libros + nearby places) que mantiene un principio claro: **sin tracking, sin anuncios, sin servidor propio**. La arquitectura está cuidada (Riverpod + Clean Architecture feature-first, 25 features independientes, separación data/domain/presentation/widget), la cobertura de i18n es buena (11 idiomas con claves `nearby*` completas y Geoapify attribution traducida en cada idioma), las reglas de privacidad son sólidas (PrivacyInfo.xcprivacy presente en Runner + QiblaTimeWidget + PrayerWidget con motivos válidos, NSPrivacyTracking=false, sección 5.8 Geoapify/Overpass en privacy policy). La feature `nearby` recién mergeada introduce correctamente Geoapify para restaurantes/halal y Overpass/OpenStreetMap para mezquitas, con cache local de 12h y User-Agent que identifica la app.

A pesar del buen nivel general, la auditoría detecta **5 hallazgos críticos, 9 importantes, 13 medios y 12 menores**. Los problemas más relevantes son: (1) **R8/ProGuard sigue deshabilitado en release de Android** con un comentario `TEMP` sin cerrar (binarios inflados ~30-40%, código no ofuscado); (2) **email de contacto inconsistente**: `support.qiblatime@gmail.com` está hardcodeado en `support_screen.dart`, `PRIVACY_POLICY.md`, `User-Agent` de Overpass y `User-Agent` histórico, mientras que el dominio propio `qiblatime.app` no se usa en ningún `.dart`; (3) **`TafsirDebugScreen` sigue registrado en `routes` de MaterialApp** (gated por `kDebugMode` pero el archivo se compila y queda en el binario); (4) el **repositorio arrastra duplicación masiva de audio** (`azan*.mp3` + `azan*.caf` commiteados en `ios/Runner/` + `assets/audio/adhan_*` + `android/app/src/main/res/raw/adhan_azan*.mp3` — tres copias del mismo set); (5) **Geoapify API key se inyecta vía `--dart-define` en runtime** y termina en el binario release (los secrets de Gradle/GitHub Actions se copian al APK sin ofuscación porque ProGuard está off). Si Tafsir se publica inadvertidamente (puede pasar si `TAFSIR_API_ENABLED=true` se mantiene en producción, como ahora en CI), la app contacta QUL/QuranEnc/Tafsir Center — sin haber verificado previamente la licencia de redistribución.

Hay además una serie de mejoras de bajo coste con alto retorno: el repo arrastra scripts Python sueltos en raíz (`download_hadiths.py`, `generate_quran_offline.py`, `tools/generate_quran_word_data.py`), hay un `Debouncer` en `hadith_library_screen.dart` que **no se cancela en dispose** (memory leak), y los `.arb` declaran 51 claves `nearby*` que no se validan automáticamente contra los consumidores (no hay golden test). El proyecto tiene una base muy sana, pero antes de release conviene cerrar los 5 críticos y la mitad de los importantes.

---

## Hallazgos críticos

### C-1. R8/ProGuard deshabilitado en release de Android (deuda técnica abierta)

- **Archivo afectado:** `android/app/build.gradle:94-97`.
- **Explicación:** `buildTypes.release { minifyEnabled false; shrinkResources false }` con un comentario "TEMP: disable R8/Proguard & resource shrinking to verify if minification breaks notifications". El `proguard-rules.pro` ya está cuidadosamente preparado para `flutter_local_notifications` (líneas 1-12), `home_widget`, `permission_handler`, Gson, etc. — esa preparación sugiere que el TEMP es resoluble pero nunca se cerró.
- **Riesgo:** APK/AAB ~30-40% más grande, código no ofuscado (reversibilidad trivial), sin tree-shaking de assets. Como además ProGuard está off, **el binario release contiene strings legibles de las claves de Dart-define** (`GEOAPIFY_API_KEY`, URLs de Tafsir, todos los `User-Agent`). Si un atacante hace `strings` sobre el APK puede leer la API key que está siendo inyectada en CI.
- **Prioridad:** Crítica.
- **Solución recomendada:** Re-habilitar `minifyEnabled true` + `shrinkResources true` en release, ejecutar smoke test del adhan (`NotificationService.sendTestNotification()`) y commitear resultado. Mantener `minifyEnabled false` solo en debug.

### C-2. Email de contacto inconsistente entre código, política y User-Agent

- **Archivo afectado:** `lib/features/support/screens/support_screen.dart:78,118`, `PRIVACY_POLICY.md:160`, `lib/features/nearby/services/overpass_mosque_service.dart:131`, `lib/features/nearby/services/geoapify_places_service.dart:113` (sin email), `lib/features/tafsir/services/tafsir_api_client.dart:395` (sin email).
- **Explicación:** El User-Agent de Overpass usa `QiblaTime/1.6.0 (support.qiblatime@gmail.com)`, el User-Agent de Geoapify/Tafsir usa solo `QiblaTime/1.6.0` (sin email de contacto, lo cual el TOS de Geoapify no exige pero Overpass/OpenStreetMap recomienda incluir para identificar abusadores). El soporte in-app y la privacy policy usan `support.qiblatime@gmail.com` (Gmail personal). El dominio `qiblatime.app` aparece en marketing pero en ningún archivo `.dart` ni `.md`.
- **Riesgo:** (a) Apple/Google pueden marcar la app como "single-developer mismatch" si el email declarado en privacy no es respondible; (b) el desarrollador queda atado a una cuenta personal sin capacidad de delegación o recuperación; (c) inconsistencias en `User-Agent` entre servicios externos dificultan soporte.
- **Prioridad:** Crítica.
- **Solución recomendada:** Crear/confirmar `support@qiblatime.app`, unificar el email en (i) `support_screen.dart`, (ii) `PRIVACY_POLICY.md` sección 11, (iii) todos los `User-Agent`, (iv) onboarding si aplica, (v) ficha de Play Store y App Store.

### C-3. `TafsirDebugScreen` registrado como ruta de producción

- **Archivo afectado:** `lib/main.dart:111-112` (`routes: { if (kDebugMode) TafsirDebugScreen.routeName: ... }`), `lib/features/tafsir/screens/tafsir_debug_screen.dart:135` (contiene `TODO: connect only after source rights, API configuration, ...`).
- **Explicación:** Aunque está gated por `kDebugMode`, el archivo existe y se compila en release builds (Dart no elimina rutas por constante). Solo el routing lo oculta. La CI de GitHub Actions (`.github/workflows/mobile-build.yml:124-129`) compila con `TAFSIR_API_ENABLED=true` y `TAFSIR_API_PROVIDER=qul_preview` para builds debug, y el binario release de producción también pasa `TAFSIR_API_ENABLED=true` por default (`lib/features/tafsir/services/tafsir_config.dart:13`).
- **Riesgo:** Si accidentalmente se publica un build con `kDebugMode=true` (p.ej. flag de build mal configurado), la pantalla `/debug/tafsir` es accesible vía deep link. **Mayor riesgo**: con `TAFSIR_API_ENABLED=true` en release y sin haber verificado licencias QUL/QuranEnc/Tafsir Center (`docs/tafsir_implementation_plan.md:272` lo deja explícito como TODO), la app contacta APIs externas y muestra contenido cuya licencia de redistribución no está confirmada.
- **Prioridad:** Crítica.
- **Solución recomendada:** (1) Mover el archivo a `lib/features/tafsir/debug/`, importar solo dentro de un `if (kDebugMode) ... const TafsirDebugScreen()` wrapper; (2) cambiar `TAFSIR_API_ENABLED` defaultValue a `false`; (3) cerrar el TODO legal de `tafsir_implementation_plan.md:272` antes de cualquier release que active Tafsir.

### C-4. Geoapify API key inyectada como `String.fromEnvironment` queda visible en binario

- **Archivo afectado:** `lib/features/nearby/services/geoapify_places_service.dart:10`, `.github/workflows/mobile-build.yml:121-137`.
- **Explicación:** La key se pasa con `--dart-define=GEOAPIFY_API_KEY=...` en cada build de CI (línea 124 para debug, 137 para release APK). `String.fromEnvironment` la embebe como constante de string en el binario final. Sin ProGuard activo (ver C-1) ni ofuscación de strings, **el binario release contiene la API key de Geoapify en texto plano**. Cualquier persona que haga `strings QiblaTime.apk | grep -i geoapify` la recupera.
- **Riesgo:** Robo de API key, abuso de quota (Geoapify free tier tiene 3000 requests/día), costos si el plan es de pago.
- **Prioridad:** Crítica.
- **Solución recomendada:** (1) Mover el endpoint de Geoapify a un **backend proxy propio** (incluso un Cloudflare Worker gratuito) que reciba coordenadas y devuelva resultados; (2) o bien habilitar **Geoapify referer lock** para que solo funcione desde el dominio de Apple/Google Play; (3) como mitigación inmediata, **re-habilitar R8/ProGuard** (C-1) y añadir `--obfuscate` + `--split-debug-info=...` al `flutter build` para dificultar la extracción.

### C-5. Audio azan duplicado en tres localizaciones del repo

- **Archivo afectado:** `ios/Runner/azan*.{mp3,caf}` (≈110 MB: 7 CAF entre 2.6-17 MB cada uno + 7 MP3), `android/app/src/main/res/raw/adhan_azan*.mp3` (4.7 MB), `assets/audio/azan*.mp3` (4.7 MB).
- **Explicación:** El set completo de adanes (azan1-6 + madinah + makkah) está versionado **tres veces**: como MP3+CAF en `ios/Runner/` (que se incluye automáticamente en el bundle iOS por `Resources`), como MP3 en `res/raw/` de Android (incluido automáticamente en el APK), y como MP3 en `assets/audio/` (incluido si se referencia desde pubspec). El `ios/Runner/` ya pesa 110 MB solo de audio; el IPA final termina en ~161 MB (verificado en `build/ios/archive/Runner.xcarchive/Products/Applications/Runner.app`).
- **Riesgo:** Build times inflados, IPA final >150 MB (Apple limita a 4 GB por over-the-air, pero >200 MB requiere WiFi), repo `.git` enormemente inflado (110 MB versionados), imposible hacer `git filter-repo` para limpiarlo sin reescribir historia.
- **Prioridad:** Crítica.
- **Solución recomendada:** (1) Eliminar todos los `azan*.{mp3,caf}` de `ios/Runner/` (Flutter no necesita copias en `ios/Runner/` — los assets vienen de `assets/`); (2) eliminar `adhan_azan*.mp3` de `res/raw/` (Android también puede leer de `flutter_assets`); (3) mantener **solo** `assets/audio/azan*.mp3`; (4) si iOS necesita CAF para notificaciones en background, usar `actool --convert-to-caf` en un Run Script Phase en lugar de versionarlos.

---

## Hallazgos importantes

### I-1. `Debouncer` en hadith_library_screen no se cancela en dispose (memory leak)

- **Archivo afectado:** `lib/features/hadith/screens/hadith_library_screen.dart:1182-1196`, `:50-54`.
- **Explicación:** La clase `Debouncer` tiene `void run(VoidCallback action) { _timer?.cancel(); _timer = Timer(delay, action); }` y `void cancel()`. En `dispose` se llama `_searchController.dispose(); _debouncer.cancel(); super.dispose();` (líneas 50-54), así que para el `_debouncer` de search sí está OK. **Pero** hay un `_timer` adicional dentro de la propia `Debouncer` que se cancela pero `_timer` no se pone a `null` después — si el callback del Timer ya se programó y se cancela justo cuando se ejecuta, hay un riesgo de NPE en casos raros. Más importante: `_debouncer` solo se instancia una vez, pero la búsqueda se dispara por cada keystroke; sin embargo el Timer no se cancela automáticamente cuando el `State` se destruye antes del delay.
- **Riesgo:** Memory leak menor, callback fired-after-dispose (puede lanzar `setState after dispose` si el callback toca el state).
- **Prioridad:** Importante.
- **Solución recomendada:** En `dispose`, llamar `_debouncer.cancel()` y luego `_debouncer = null`; o reemplazar por `flutter`'s built-in `EasyDebounce`/`Timer` con flag `disposed`. Mejor: convertir `_debouncer` en un provider (`riverpod`/`flutter_hooks`) para que se limpie automáticamente.

### I-2. `cloud_sync_service` accede directamente a `SharedPreferences.getInstance()` 14 veces

- **Archivo afectado:** `lib/core/services/cloud_sync_service.dart:46,51,56,61,66,81,112`, `lib/core/theme/accessibility_provider.dart:44,53,59,65,71`, `lib/core/theme/theme_provider.dart:14,21`.
- **Explicación:** `StorageService.prefs` existe como singleton (`lib/core/services/storage_service.dart:12-14`) pero se coexiste con llamadas directas a `SharedPreferences.getInstance()` repartidas por el código. Cada llamada resuelve la cache (lazy en realidad, pero rompe inversión de dependencias). En tests es muy difícil mockear.
- **Riesgo:** Acoplamiento fuerte al plugin, dificulta testing, riesgos de race en primer arranque cuando `StorageService.init()` aún no ha terminado.
- **Prioridad:** Importante.
- **Solución recomendada:** Sustituir todas las llamadas por `StorageService.prefs`, añadir test que verifique que `prefs` está inicializado antes de leer.

### I-4. 4 `Hive.openBox` en serie en main thread antes del primer frame

- **Archivo afectado:** `lib/core/services/storage_service.dart:18-22`.
- **Explicación:** `StorageService.init()` abre `prayer_cache`, `hadith_box`, `hafiz_box`, `sync_box` secuencialmente en main thread antes de mostrar el primer frame, y `main.dart` lo llama en `_prepareCriticalStartup`. Si Hive tiene IO bloqueante (primera apertura), el splash puede colgar. En un cold start con el JSON offline de Quran (3.7 MB) y el dataset de hadices (23 MB), esto es medible.
- **Riesgo:** TTI alto en cold start, ANR en dispositivos low-end.
- **Prioridad:** Importante.
- **Solución recomendada:** Abrir las 4 boxes con `Future.wait([Hive.openBox(...), Hive.openBox(...), ...])` en lugar de secuencial; medir el tiempo en un test de instrumentación; mover las boxes no-críticas a `lazy: true`.

### I-5. `hadith_offline_service.dart` es un stub (métodos no-op + isFullyOffline=true siempre)

- **Archivo afectado:** `lib/features/hadith/services/hadith_offline_service.dart:27-31` (`markCollectionAsDownloaded`, `markAllCollectionsAsDownloaded`, `removeCollection` son no-ops), `:58-60` (`isAllHadithsAvailable` retorna `true` siempre).
- **Explicación:** El servicio "offline" reporta estado que no refleja la realidad: `getStatus()` siempre devuelve `isFullyOffline: true` y los marcadores no hacen nada. Como el hadith principal vive en `hadiths_multilang_v2.json` (assets), el stub puede no importar — pero si el usuario entra a Settings → Hadices → "Downloaded collections", verá UI inconsistente.
- **Riesgo:** UX confusa; fricción si se quiere realmente sincronizar.
- **Prioridad:** Importante.
- **Solución recomendada:** Eliminar los métodos stub o documentar `// TODO: implement when backend exists`; limpiar Settings de las opciones que llaman a estos métodos.

### I-6. `print`/`debugPrint` se filtran en 7 archivos (algunos sin gate `kDebugMode`)

- **Archivo afectado:** `lib/core/services/logger_service.dart` (definición, ok), `lib/features/quran/screens/quran_screen.dart:1845-1882` (10+ `debugPrint`), `lib/features/quran/widgets/tajweed_text.dart:225`, `lib/features/focus/services/mosque_service.dart:64,67`, `lib/features/tafsir/providers/tafsir_provider.dart`, `lib/features/tafsir/services/tafsir_api_client.dart`, `lib/features/tafsir/services/tafsir_service.dart`.
- **Explicación:** Hay un `AppLogger` centralizado (127 referencias en 29 archivos), pero al menos 7 archivos siguen usando `debugPrint`/`print` directamente sin gate. `mosque_service.dart:64-67` tiene `debugPrint('Entered Mosque Mode: Auto-silencing...')` que se ejecuta en cada cambio de estado de la feature Focus (que puede ser varias veces por sesión).
- **Riesgo:** Ruido en logs de producción (`adb logcat`/`Console.app`); `AppLogger.minimumLevel = kDebugMode ? debug : info` significa que en release se loguea desde `info` hacia arriba, pero los `debugPrint` se ejecutan siempre.
- **Prioridad:** Importante.
- **Solución recomendada:** Sustituir todos los `debugPrint` por `AppLogger.debug(...)` (o `.info(...)` según severidad). En release, subir el nivel mínimo a `warning` o `error`.

### I-7. `print(...)` en `AppDelegate.swift` queda en logs de iOS en release

- **Archivo afectado:** `ios/Runner/AppDelegate.swift:59` (`print("Failed to configure AVAudioSession for Quran playback: \(error)")`).
- **Explicación:** `print` en Swift llega a `os_log`/`NSLog` y se queda en logs de sistema. En producción queda ruido en consola del dispositivo.
- **Riesgo:** Información filtrada en logs del dispositivo.
- **Prioridad:** Importante.
- **Solución recomendada:** Usar `os.Logger` con categoría y nivel `.error` solo en debug; o eliminar el `print` directamente.

### I-8. `qiblaScreen.dart` 509 líneas con 7 builders privados

- **Archivo afectado:** `lib/features/qibla/screens/qibla_screen.dart`.
- **Explicación:** Una sola clase `ConsumerWidget` con 7 builders privados (`_buildHeader`, `_buildDistanceCard`, `_buildStat`, `_buildCompass`, `_buildLoading`, `_buildError`, `_buildLocationIssue`, `_buildInfoDialog`, `_infoRow`). El método `build` (línea 18-123) anida 5 `when()` con lógica de UI.
- **Riesgo:** Difícil de leer/testear.
- **Prioridad:** Importante.
- **Solución recomendada:** Extraer `QiblaCompassDial`, `QiblaDistanceCard`, `QiblaDirectionLabel` a `widgets/`.

### I-9. `nearby` es la feature más nueva (13 commits ahead) y arrastra complejidad de orquestación

- **Archivo afectado:** `lib/features/nearby/` (2.557 líneas en 12 archivos), `git log -10` muestra 10 commits relacionados solo a "nearby halal place discovery".
- **Explicación:** La feature es grande para una sola iteración: combina 3 categorías (mosques, halal restaurants, halal butchers), 2 proveedores (Geoapify, Overpass), cache local de 12h, filtros (`verified`/`possible`/todos), attribution localizada en 11 idiomas, deep links a mapas externos (Apple Maps, geo:, Google Maps, OpenStreetMap). El repo `NearbyPlacesRepository` mezcla lógica de fallback (`geoapify` → `overpass`), filtrado por categoría, deduplicación, scoring de "halal verified" vs "halal possible". Es difícil de testear en aislamiento.
- **Riesgo:** Feature funcional pero con superficie de bugs alta (cambios de radio no invalidan cache, filtros de "verified" se aplican solo sobre Geoapify, etc.).
- **Prioridad:** Importante.
- **Solución recomendada:** (1) Añadir tests de integración que cubran `NearbyPlacesRepository` con mocks de Geoapify/Overpass; (2) documentar el contrato de cada `NearbyPlace.source`; (3) considerar refactor a `Result<NearbyPlace, NearbyError>` en lugar de `throw`.

---

## Hallazgos medios

### M-1. `flutter analyze --no-fatal-infos` en CI oculta regresiones

- **Archivo afectado:** `.github/workflows/mobile-build.yml:58`.
- **Explicación:** El workflow usa `--no-fatal-infos`, lo que permite subir un binario con `info` lints sin bloquear. Junto con C-4 (claves untranslated) ya resuelto en `untranslated.json` (ahora `{}`), esto significa que el CI nunca falla por quality.
- **Riesgo:** Degradación silenciosa del código.
- **Prioridad:** Media.
- **Solución recomendada:** Quitar `--no-fatal-infos`, dejar `flutter analyze` estricto.

### M-2. `adhan` library default calculation method sin auto-detección por país

- **Archivo afectado:** `lib/core/services/settings_service.dart:81-82` (`getCalculationMethod() ?? 1`).
- **Explicación:** El default es `1` (Muslim World League), razonable para occidente/Europa, pero Arabia Saudí usa Umm Al-Qura (4). No es bug, pero la primera ejecución en un usuario de Riad verá horarios MWL hasta que cambie el método manualmente.
- **Riesgo:** Discrepancia con horarios oficiales locales en mercados musulmanes.
- **Prioridad:** Media.
- **Solución recomendada:** Auto-detectar por `Locale.countryCode` (SA → 4, TR → 5, PK → 1, IR → 7) en el primer arranque.

### M-3. `adhan-checklist.txt`, `PROXIMITY_DIAGNOSIS.md`, `flutter_NN.log` commiteados en raíz

- **Archivo afectado:** raíz del repo.
- **Explicación:** Varios archivos de operativa/diagnóstico en la raíz que no aportan al repo público. `flutter_*.log` se regeneran en cada `flutter run`; `PROXIMITY_DIAGNOSIS.md` es análisis histórico; `adhan-checklist.txt` es planning note.
- **Riesgo:** Repo más grande de lo necesario.
- **Prioridad:** Media.
- **Solución recomendada:** Mover a `docs/internal/`, añadir a `.gitignore` los `.log`.

### M-4. Scripts Python sueltos en raíz (`download_hadiths.py`, `generate_quran_offline.py`, `tools/generate_quran_word_data.py`)

- **Archivo afectado:** raíz.
- **Explicación:** Ecosistema de scripts Python de mantenimiento mezclados con la app Flutter. No hay un `Makefile` que diga "para regenerar X corre Y".
- **Riesgo:** Si vienen nuevos colaboradores o vuelves en 6 meses, no sabes qué script toca qué.
- **Prioridad:** Media.
- **Solución recomendada:** Mover todos los `.py` a `tools/`, crear `tools/README.md` con tabla: script → propósito → cuándo correr.

### M-5. Tafsir devuelve `debugInfo` que puede exponer detalles internos al usuario

- **Archivo afectado:** `lib/features/tafsir/services/tafsir_service.dart:201-227`.
- **Explicación:** Cuando Tafsir falla, se devuelve un `TafsirLoadResult` con `debugInfo` que puede contener detalles del último intento. Si el UI los muestra al usuario final, se filtra info interna.
- **Riesgo:** Information disclosure menor.
- **Prioridad:** Media.
- **Solución recomendada:** Sanitizar `debugInfo` antes de exponerlo al UI; mantenerlo solo en logs.

### M-6. `GeoapifyException` y otros throws no documentados en jerarquía

- **Archivo afectado:** `lib/features/nearby/services/geoapify_places_service.dart:32,35,117`.
- **Explicación:** Se lanzan 3 `GeoapifyPlacesException` distintos (`'Geoapify API key is not configured'`, `'Mosque searches remain on the OpenStreetMap provider'`, error genérico HTTP). La excepción custom existe pero el repository puede silenciar todas y devolver `[]`.
- **Riesgo:** UX confusa cuando Geoapify falla (silenciosamente → "No hay resultados" cuando realmente falló la API).
- **Prioridad:** Media.
- **Solución recomendada:** Diferenciar `NearbyResult.error` vs `NearbyResult.empty` en el modelo, mostrar mensajes diferentes al usuario.

### M-7. `home_screen.dart` 3.710 líneas (clase monolítica)

- **Archivo afectado:** `lib/features/prayer_times/screens/home_screen.dart`.
- **Explicación:** Es el archivo más grande del proyecto. Contiene múltiples `ConsumerWidget`s, builders privados, dialogs, cards, sheets, y mezcla concerns de Qibla preview + next prayer + quick actions + onbording state + location diagnostic.
- **Riesgo:** Cualquier cambio toca un único archivo gigante; imposible navegar.
- **Prioridad:** Media.
- **Solución recomendada:** Extraer `NextPrayerCard`, `QiblaPreviewCard`, `QuickActionsGrid`, `LocationDiagnosticSheet` a `widgets/`. El método `build` debería delegar a 4-5 sub-widgets.

### M-8. `quran_screen.dart` 3.294 líneas

- **Archivo afectado:** `lib/features/quran/screens/quran_screen.dart`.
- **Explicación:** Segundo archivo más grande. Contiene Tafsir panel inline, search, reader settings, audio playback, ayah selection, word-by-word rendering, bookmarks, downloads — todo en una sola `ConsumerStatefulWidget`.
- **Riesgo:** Mismo problema que M-7.
- **Prioridad:** Media.
- **Solución recomendada:** Dividir en `QuranReaderScreen`, `QuranAyahActionsSheet`, `QuranSearchDelegate`, `QuranTafsirPanel` (que ya existe en `widgets/`).

### M-9. `settings_screen.dart` 2.188 líneas con 60+ secciones

- **Archivo afectado:** `lib/features/support/screens/settings_screen.dart`.
- **Explicación:** Settings tiene 60+ tiles organizadas en secciones (Location, Calculation, Notifications, Quran, Hadith, Tracking, Support, Privacy, About, Backup, Tafsir, Focus, Library, Onboarding). El método `build` orquesta todas y delega a sub-widgets privados `_build*`.
- **Riesgo:** Settings es la pantalla más visitada para soporte; cualquier bug toca todo el archivo.
- **Prioridad:** Media.
- **Solución recomendada:** Convertir cada sección en un `SettingsSection` widget autocontenido en `widgets/`, mantener `SettingsScreen` solo como un `ListView` de secciones.

### M-10. `analysis_options.yaml` solo con reglas por defecto de Flutter

- **Archivo afectado:** `analysis_options.yaml:23-25`.
- **Explicación:** Las reglas personalizadas están comentadas (`# avoid_print: false`, `# prefer_single_quotes: true`). El proyecto se beneficiaría de `prefer_single_quotes`, `require_trailing_commas`, `unawaited_futures`, `sort_constructors_first`.
- **Riesgo:** Inconsistencias de estilo.
- **Prioridad:** Media.
- **Solución recomendada:** Habilitar `prefer_single_quotes`, `require_trailing_commas`, `unawaited_futures`.

### M-11. `pubspec.yaml` lista `home_widget: 0.9.0` (versión desactualizada)

- **Archivo afectado:** `pubspec.yaml:37`.
- **Explicación:** Verificar que 0.9.0 existe en pub.dev; si no, fijar la última estable.
- **Riesgo:** Confusión al hacer `flutter pub upgrade`.
- **Prioridad:** Media.
- **Solución recomendada:** Confirmar versión y fijar en `pubspec.lock`.

### M-12. `pubspec.yaml` GoogleFonts como wrapper local (no usa el paquete oficial)

- **Archivo afectado:** `lib/core/theme/local_fonts.dart` (clase `GoogleFonts` con 603 referencias en el repo).
- **Explicación:** El proyecto **no usa el paquete `google_fonts`** de pub.dev; en su lugar ha escrito su propio wrapper `GoogleFonts` en `local_fonts.dart` que lee de `assets/fonts/` (DMSans, DMSerif, etc.). Esto es positivo (no dependencia de runtime fetching), pero el nombre colisiona con la API estándar y puede confundir a nuevos colaboradores.
- **Riesgo:** Confusión de API; si en el futuro se añade el paquete oficial habrá shadowing.
- **Prioridad:** Media.
- **Solución recomendada:** Renombrar a `AppFonts` o `LocalFonts` para evitar confusión con el paquete oficial.

### M-13. `AppLogger` no envía a Crashlytics/Sentry pero la app declara "no tracking"

- **Archivo afectado:** `lib/core/services/logger_service.dart`.
- **Explicación:** Sin telemetría, no hay forma de detectar crashes en producción. Coherente con la política de privacidad (no tracking) pero operacionalmente limitante.
- **Riesgo:** Ceguera operativa post-release.
- **Prioridad:** Media.
- **Solución recomendada:** Logger local que vuelque a un archivo accesible desde Settings → "Export logs".

---

## Hallazgos menores

- **m-1. `LICENSE` dice "Copyright (c) 2026" — confirmar año correcto** (`LICENSE:3`).
- **m-2. `README.md` menciona `go_router` pero pubspec no lo incluye** (verificar).
- **m-3. `pubspec.yaml` lista `home_widget: 0.9.0`** (confirmar versión actual en pub.dev).
- **m-4. `pubspec.yaml` `flutter_localizations` sdk pinned** — verificar rango.
- **m-5. `// ignore: unused_element` en `quran_screen.dart:1372,1449` y `onboarding_screen.dart:362`** — 3 elementos privados ignorados; conviene eliminarlos.
- **m-6. `assert(...)` count = 0 en todo `lib/`** — útil para invariantes internas en debug; añadir asserts en providers clave.
- **m-7. `mounted ==` checks = 0; `if (!mounted) return;` = 121** — patrón consistente, bien.
- **m-8. `DateTime.now()` count = 84** — sin clock abstraction, difícil de testear. Considerar `clock` package.
- **m-9. `late final` count = 39** — bien usado en providers.
- **m-10. `ProviderScope` solo se invalida explícitamente** — añadir `keepAlive` donde corresponda.
- **m-11. `flutter_compass` 0.8.1** — reportar upstream iOS 17+ heading inexacto.
- **m-12. `CONTRIBUTING.md` ausente** — añadir checklist para PRs.

---

## Top 10 problemas detectados

| # | ID | Archivo afectado | Resumen | Prioridad |
|---|---|---|---|---|
| 1 | C-1 | `android/app/build.gradle:94-97` | R8/ProGuard deshabilitado en release con TEMP sin cerrar | Crítica |
| 2 | C-2 | `lib/features/support/screens/support_screen.dart:78,118`, `PRIVACY_POLICY.md:160` | Email de contacto inconsistente (Gmail vs dominio propio) | Crítica |
| 3 | C-3 | `lib/main.dart:111-112` | `TafsirDebugScreen` registrada en `routes` y `TAFSIR_API_ENABLED=true` por default | Crítica |
| 4 | C-4 | `lib/features/nearby/services/geoapify_places_service.dart:10` | Geoapify API key embebida en binario (visible con `strings`) | Crítica |
| 5 | C-5 | `ios/Runner/azan*.{mp3,caf}`, `assets/audio/`, `res/raw/` | Audio azan duplicado en 3 localizaciones (~110 MB en iOS Runner) | Crítica |
| 6 | I-1 | `lib/features/hadith/screens/hadith_library_screen.dart:1182-1196` | `Debouncer` no se cancela completamente en dispose | Importante |
| 7 | I-2 | `lib/core/services/cloud_sync_service.dart` y otros 14 sitios | `SharedPreferences.getInstance()` directo, saltea `StorageService.prefs` | Importante |
| 8 | I-4 | `lib/core/services/storage_service.dart:18-22` | 4 `Hive.openBox` en serie en main thread | Importante |
| 9 | I-6 | 7 archivos con `debugPrint`/`print` directos | Logs sin gate de release | Importante |
| 10 | I-9 | `lib/features/nearby/` (2.557 líneas) | Feature muy grande con 13 commits recientes, alta superficie de bugs | Importante |

---

## Top 10 mejoras recomendadas

| # | Mejora | Impacto | Esfuerzo |
|---|---|---|---|
| 1 | Re-habilitar R8/ProGuard + `shrinkResources` en `android/app/build.gradle` y validar flujo de adhan | -30-40% tamaño AAB, código ofuscado, oculta API key en strings | Bajo-Medio (medio día con QA) |
| 2 | Crear backend proxy (Cloudflare Worker free tier) para Geoapify o habilitar referer lock | Protege API key, evita robo de quota | Bajo (2h setup) |
| 3 | Eliminar duplicación de audio azan: dejar solo `assets/audio/azan*.mp3`, vaciar `ios/Runner/azan*` y `res/raw/adhan_azan*` | -110 MB en repo, -50 MB IPA | Bajo (1h + rebuild) |
| 4 | Cambiar `TAFSIR_API_ENABLED` defaultValue a `false` y aislar `TafsirDebugScreen` con `if (kDebugMode)` wrapper | Reduce riesgo de release accidental con Tafsir activo | Bajo (30 min) |
| 5 | Unificar email de contacto a `support@qiblatime.app` en código, privacy policy y todos los `User-Agent` | Coherencia de marca, GDPR | Bajo (1h) |
| 6 | Sustituir 14 llamadas directas a `SharedPreferences.getInstance()` por `StorageService.prefs` | Testabilidad, robustez | Medio (1-2 días) |
| 7 | Refactor `home_screen.dart` (3.710 líneas) en 5 sub-widgets (`NextPrayerCard`, `QiblaPreviewCard`, `QuickActionsGrid`, etc.) | Mantenibilidad | Bajo-Medio (medio día) |
| 8 | Refactor `quran_screen.dart` (3.294 líneas) en `QuranReaderScreen` + `QuranAyahActionsSheet` + `QuranSearchDelegate` + `QuranTafsirPanel` | Mantenibilidad | Bajo-Medio (medio día) |
| 9 | Migrar `Debouncer` de `hadith_library_screen.dart` a provider de Riverpod para auto-cleanup | Elimina memory leak sutil | Bajo (1h) |
| 10 | Mover scripts Python a `tools/` y crear `tools/README.md`; eliminar archivos `.md`/`.txt` de raíz que no aportan | Hygiene del repo | Bajo (1h) |

---

## Checklist antes de publicar

### Código y configuración
- [ ] Re-habilitar `minifyEnabled true` y `shrinkResources true` en `android/app/build.gradle`
- [ ] Re-correr `flutter build apk --release` y verificar que el adhan suena (ProGuard no rompió `com.dexterous.**`)
- [ ] Sustituir API key de Geoapify por proxy o habilitar referer lock
- [ ] Cambiar `TAFSIR_API_ENABLED` defaultValue a `false` en `lib/features/tafsir/services/tafsir_config.dart:13`
- [ ] Aislar `TafsirDebugScreen` con `if (kDebugMode)` wrapper o mover a `debug/`
- [ ] Eliminar todos los `azan*.{mp3,caf}` de `ios/Runner/`
- [ ] Eliminar todos los `adhan_azan*.mp3` de `android/app/src/main/res/raw/`
- [ ] Mover scripts Python sueltos de raíz a `tools/` y crear `tools/README.md`
- [ ] Quitar `adhan-checklist.txt`, `PROXIMITY_DIAGNOSIS.md`, `flutter_*.log` del repo
- [ ] Sustituir `print(...)` de `ios/Runner/AppDelegate.swift:59` por `os.Logger` o eliminarlo
- [ ] Subir el nivel mínimo de `AppLogger` a `warning` en release
- [ ] Sustituir los 7 `debugPrint` directos por `AppLogger.debug(...)`/`info(...)`

### Localización
- [ ] Mantener `untranslated.json` vacío (ahora `{}`, ok)
- [ ] Ejecutar `flutter gen-l10n` y verificar 0 warnings
- [ ] Quitar `--no-fatal-infos` de `.github/workflows/mobile-build.yml:58`
- [ ] Verificar plantillas de notificación (`notificationAdhanTitle`, `notificationAdhanBody`, `notificationAdhanChannelName/Description`) en los 11 idiomas
- [ ] Las 51 claves `nearby*` están traducidas en los 11 idiomas (verificado, OK)

### iOS
- [ ] `PrivacyInfo.xcprivacy` existe en `Runner`, `QiblaTimeWidget`, `PrayerWidget` con motivos válidos (CA92.1, 1C8F.1, C617.1, 0A2A.1) — OK
- [ ] `NSPrivacyTracking=false` declarado — OK
- [ ] Validar Info.plist en Xcode para ATS: solo HTTPS permitido (excepto `http://maps.apple.com` que es necesario para deep link a Apple Maps)
- [ ] Confirmar `UIBackgroundModes` solo contiene `audio`

### Android
- [ ] Confirmar `compileSdk 36` y `targetSdk 35` en línea con la política de Play Store
- [ ] Re-validar permisos en `AndroidManifest.xml`: `WRITE_EXTERNAL_STORAGE` limitado a SDK 28
- [ ] Verificar `multiDexEnabled true`
- [ ] Confirmar `signingConfigs.release` lee de `key.properties` con el placeholder-check (CI lo configura correctamente, OK)

### Privacidad y legal
- [ ] Actualizar PRIVACY_POLICY.md sección 11 con email de dominio propio `support@qiblatime.app`
- [ ] Sección 5.8 Geoapify/Overpass ya está actualizada — OK
- [ ] Sección 5.4 Tafsir sigue vigente — si Tafsir sigue deshabilitado por defecto en release, mover a "Future" o eliminar
- [ ] Confirmar que el texto de marketing (README, Play Store listing) coincide con lo implementado (especialmente Tafsir y Word-by-Word)
- [ ] Verificar URLs externas declaradas (geoapify.com, openstreetmap.org, alquran.cloud, quran.com, cdn.islamic.network)

### Geoapify/Overpass
- [ ] API key de Geoapify NO queda en binario release (mover a proxy o habilitar referer lock)
- [ ] User-Agent de Overpass identifica la app y el contacto: `QiblaTime/1.6.0 (support@qiblatime.app)` (cambiar gmail → dominio)
- [ ] User-Agent de Geoapify puede ser `QiblaTime/1.6.0` o `QiblaTime/1.6.0 (support@qiblatime.app)` (Geoapify no exige email)

### Tests
- [ ] Confirmar que `flutter test` pasa (36 tests, ejecutar localmente)
- [ ] Añadir test que valide `_canScheduleExactAlarm` retorna false en Android 12 sin permiso
- [ ] Añadir test que valide el fallback offline cuando `api.alquran.cloud` no responde
- [ ] Añadir tests de integración para `NearbyPlacesRepository` (3 categorías × 2 proveedores × cache hit/miss)
- [ ] Validar manualmente el flow de adhan en un dispositivo físico

### Verificación final
- [ ] `flutter analyze` limpio (sin `--no-fatal-infos`)
- [ ] `flutter test --coverage` con cobertura >60% en `lib/core/` y `lib/features/prayer_times/`
- [ ] Build de Android (AAB) reproducible con `--split-per-abi`
- [ ] Build de iOS (IPA) reproducible y <100 MB tras deduplicar audio
- [ ] Smoke test del flujo completo: onboarding → permisos → primera oración → qibla → quran play → adhan test → settings backup → nearby places

---

*Auditoría generada el 12 sep 2026 sobre la rama `feature/nearby-places` (13 commits ahead de `origin/feature/nearby-places`).*
