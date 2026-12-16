import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qibla_time/features/focus/screens/focus_mode_screen.dart';
import 'package:qibla_time/features/focus/services/focus_service.dart';
import 'package:qibla_time/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const dndChannel = MethodChannel('com.qiblatime/dnd');

  setUp(() {
    messenger.setMockMethodCallHandler(dndChannel, (_) async => false);
    messenger.setMockMethodCallHandler(
        SystemChannels.platform, (_) async => null);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(dndChannel, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('an initially covered sensor and repeated readings are not counted', () {
    var probe = const FocusSensorCheck();
    for (final near in [true, true, false, false, true, true, false]) {
      probe = probe.read(near);
    }
    expect(probe.cycles, 1);
    expect(probe.phase, FocusSensorCheckPhase.ready);
    probe = probe.read(true);
    expect(probe.phase, FocusSensorCheckPhase.detected);
    expect(probe.cycles, 1);
    probe = probe.read(false).read(true).read(false);
    expect(probe.phase, FocusSensorCheckPhase.complete);
    expect(probe.cycles, 2);
  });

  test('practice leaves prayer count and previous prostration unchanged',
      () async {
    final sensor = StreamController<int>.broadcast(sync: true);
    final focus = FocusNotifier(proximityReadings: sensor.stream);
    await focus.activate();
    sensor.add(0);
    sensor.add(1);
    sensor.add(0);
    expect(focus.state.sujudCount, 1);
    expect(focus.startSensorCheck(), isTrue);
    for (final value in [1, 0, 1, 0]) {
      sensor.add(value);
    }
    expect(focus.state.sensorCheck.cycles, 2);
    expect(focus.state.rakahs, 0);
    expect(focus.state.sujudCount, 1);
    focus.finishSensorCheck();
    expect(focus.state.isCheckingSensor, isFalse);
    expect(focus.state.sujudCount, 1);
    await focus.deactivate();
    focus.dispose();
    await sensor.close();
  });

  testWidgets('Spanish sheet shows detection and no-sensor feedback',
      (tester) async {
    final sensor = StreamController<int>.broadcast(sync: true);
    final notifier = FocusNotifier(proximityReadings: sensor.stream);
    await notifier.activate();
    notifier.startSensorCheck();
    await tester.pumpWidget(ProviderScope(
      overrides: [focusProvider.overrideWith((_) => notifier)],
      child: const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: FocusSensorCheckSheet()),
      ),
    ));
    final l10n = lookupAppLocalizations(const Locale('es'));
    await tester.pumpAndSettle();
    expect(find.text(l10n.focusSensorCheckClear), findsOneWidget);
    sensor.add(0);
    await tester.pump();
    expect(find.text(l10n.focusSensorCheckCover), findsOneWidget);
    sensor.add(1);
    await tester.pump();
    expect(find.text(l10n.focusSensorCheckUncover), findsOneWidget);
    for (final value in [0, 1, 0]) {
      sensor.add(value);
    }
    await tester.pump();
    expect(find.text(l10n.focusSensorCheckDone), findsOneWidget);
    expect(find.text('2 / 2'), findsOneWidget);
    sensor.addError(StateError('probe error'));
    await tester.pump();
    expect(find.text(l10n.focusSensorCheckUnavailable), findsOneWidget);
    expect(find.text('2 / 2'), findsNothing);
    expect(notifier.state.rakahs, 0);
    await notifier.deactivate();
    await tester.pumpWidget(const SizedBox.shrink());
    await sensor.close();
  });

  testWidgets('the real placement guide opens and closes the practice',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final sensor = StreamController<int>.broadcast(sync: true);
    final notifier = FocusNotifier(proximityReadings: sensor.stream);
    final l10n = lookupAppLocalizations(const Locale('es'));
    await tester.pumpWidget(ProviderScope(
      overrides: [focusProvider.overrideWith((_) => notifier)],
      child: const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: FocusModeScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text(l10n.focusModePlacementGuideTitle), findsOneWidget);
    final start = find.text(l10n.focusSensorCheckTitle);
    await tester.ensureVisible(start);
    await tester.tap(start);
    await tester.pumpAndSettle();
    expect(find.byType(FocusSensorCheckSheet), findsOneWidget);
    expect(notifier.state.isCheckingSensor, isTrue);
    for (final value in [0, 1, 0, 1, 0]) {
      sensor.add(value);
    }
    await tester.pump();
    expect(find.text(l10n.focusSensorCheckDone), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('focus-sensor-check-close')));
    await tester.pumpAndSettle();
    expect(find.byType(FocusSensorCheckSheet), findsNothing);
    expect(notifier.state.isCheckingSensor, isFalse);
    expect(notifier.state.rakahs, 0);
    await notifier.deactivate();
    await sensor.close();
  });
}
