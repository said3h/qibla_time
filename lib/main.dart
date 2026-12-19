import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'core/localization/locale_controller.dart';
import 'core/services/logger_service.dart';
import 'core/services/storage_service.dart';
import 'core/theme/accessibility_provider.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'l10n/l10n.dart';

import 'features/onboarding/screens/onboarding_gate.dart';
import 'features/prayer_times/services/adhan_manager.dart';
import 'features/prayer_times/services/notification_service.dart';
import 'features/prayer_times/services/widget_sync_service.dart';
import 'features/support/screens/daily_dua_detail_screen.dart';
import 'features/tafsir/screens/tafsir_debug_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _prepareCriticalStartup();

  // Ensure prayer notifications get scheduled even if the user stays in
  // onboarding (clean install) and never reaches HomeScreen yet.
  final container = ProviderContainer();
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const QiblaTimeApp(),
    ),
  );

  // Don't block app startup on plugin initialization, location or permissions.
  // This keeps iOS resilient if a native plugin throws before the first frame.
  Future<void>(() async {
    await _runStartupTask(
      'NotificationService.initialize',
      NotificationService.instance.initialize,
    );
    await _runStartupTask(
      'AdhanManager.scheduleTodayAdhans',
      () => container.read(adhanManagerProvider).scheduleTodayAdhans(),
    );
  });
}

Future<void> _prepareCriticalStartup() async {
  await _runStartupTask('StorageService.init', StorageService.init);
  await _runStartupTask('AppLocaleController.prime', AppLocaleController.prime);
}

Future<void> _runStartupTask(
  String name,
  Future<void> Function() task,
) async {
  try {
    await task();
  } catch (e, st) {
    AppLogger.error('$name failed during startup', error: e, stackTrace: st);
  }
}

class QiblaTimeApp extends ConsumerStatefulWidget {
  const QiblaTimeApp({super.key});

  @override
  ConsumerState<QiblaTimeApp> createState() => _QiblaTimeAppState();
}

class _QiblaTimeAppState extends ConsumerState<QiblaTimeApp> {
  final _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<Uri?>? _widgetClickSubscription;
  String? _pendingDuaId;

  @override
  void initState() {
    super.initState();
    _widgetClickSubscription = HomeWidget.widgetClicked.listen(_openWidgetUri);
    unawaited(_configureWidgetAndReadLaunch());
  }

  @override
  void dispose() {
    _widgetClickSubscription?.cancel();
    super.dispose();
  }

  Future<void> _configureWidgetAndReadLaunch() async {
    try {
      await WidgetSyncService().configure();
    } catch (error, stackTrace) {
      AppLogger.error('Could not configure home widget',
          error: error, stackTrace: stackTrace);
    }
    try {
      _openWidgetUri(await HomeWidget.initiallyLaunchedFromHomeWidget());
    } catch (error, stackTrace) {
      AppLogger.error('Could not read widget launch URI',
          error: error, stackTrace: stackTrace);
    }
  }

  void _openWidgetUri(Uri? uri) {
    if (uri == null || uri.scheme != 'qiblatime' || uri.host != 'daily-dua') {
      return;
    }
    final id = uri.queryParameters['id'];
    if (id == null || id.isEmpty) return;
    final navigator = _navigatorKey.currentState;
    if (navigator == null) {
      _pendingDuaId = id;
      return;
    }
    _pushDua(navigator, id);
  }

  void _pushPendingDua() {
    final id = _pendingDuaId;
    final navigator = _navigatorKey.currentState;
    if (id == null || navigator == null) return;
    _pendingDuaId = null;
    _pushDua(navigator, id);
  }

  void _pushDua(NavigatorState navigator, String id) {
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder: (_) => DailyDuaDetailScreen(duaId: id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String>(currentLanguageCodeProvider, (_, next) {
      unawaited(_syncWidgetLanguage(next));
    });
    final themeName = ref.watch(themeControllerProvider);
    final appLocale = ref.watch(appLocaleControllerProvider);
    final accessibility = ref.watch(accessibilityControllerProvider);
    var tokens = QiblaThemes.fromName(themeName);
    if (accessibility.highContrast) {
      tokens = tokens.copyWith(
        bgSurface: Color.alphaBlend(
          tokens.primary.withValues(alpha: 0.06),
          tokens.bgSurface,
        ),
        border: tokens.primary.withValues(alpha: 0.42),
        textSecondary: tokens.textPrimary,
        textMuted: tokens.textSecondary,
      );
    }
    QiblaThemes.currentName = themeName;

    return MaterialApp(
      navigatorKey: _navigatorKey,
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      locale: appLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: AppTheme.buildTheme(tokens),
      builder: (context, child) {
        if (_pendingDuaId != null) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _pushPendingDua());
        }
        final mediaQuery = MediaQuery.of(context);
        final textScale =
            mediaQuery.textScaler.scale(1) * accessibility.fontScale;
        final effectiveBold =
            accessibility.useSystemBoldText ? mediaQuery.boldText : false;
        return MediaQuery(
          data: mediaQuery.copyWith(
            textScaler: TextScaler.linear(textScale),
            boldText: effectiveBold,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const OnboardingGate(),
      routes: {
        if (kDebugMode)
          TafsirDebugScreen.routeName: (_) => const TafsirDebugScreen(),
      },
    );
  }

  Future<void> _syncWidgetLanguage(String languageCode) async {
    try {
      await WidgetSyncService().syncDailyDuaSchedule(languageCode);
    } catch (error, stackTrace) {
      AppLogger.error('Could not update widget dua language',
          error: error, stackTrace: stackTrace);
    }
  }
}
