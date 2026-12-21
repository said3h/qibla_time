import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_widget/home_widget.dart';
import 'package:qibla_time/features/prayer_times/services/widget_sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('home_widget');

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    HomeWidget.groupId = null;
  });

  test(
      'configures App Group, verifies write/read-back, and reloads unchanged data',
      () async {
    final values = <String, Object?>{
      WidgetSyncService.widgetReadDiagnosticKey:
          '{"decodedPrayerCount":42,"nextPrayerName":"Fajr"}',
    };
    final methods = <String>[];
    var appGroupConfigured = false;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      methods.add(call.method);
      switch (call.method) {
        case 'setAppGroupId':
          expect(call.arguments['groupId'], WidgetSyncService.appGroupId);
          appGroupConfigured = true;
          return true;
        case 'getWidgetData':
          expect(appGroupConfigured, isTrue);
          final args = Map<String, Object?>.from(call.arguments as Map);
          return values[args['id']] ?? args['defaultValue'];
        case 'saveWidgetData':
          expect(appGroupConfigured, isTrue);
          final args = Map<String, Object?>.from(call.arguments as Map);
          values[args['id']! as String] = args['data'];
          return true;
        case 'updateWidget':
          expect(call.arguments['ios'], WidgetSyncService.iOSWidgetName);
          return true;
        default:
          fail('Unexpected HomeWidget call: ${call.method}');
      }
    });

    const timeline =
        '[{"name":"Fajr","timeLabel":"06:39","timestampMs":1797745140000}]';
    final service = WidgetSyncService();
    await service.syncPrayerTimeline(timeline);
    await service.syncPrayerTimeline(timeline);
    final stored = await HomeWidget.getWidgetData<String>(
      WidgetSyncService.prayerTimelineKey,
    );
    final widgetRead = await service.readWidgetExtensionDiagnostic();

    expect(WidgetSyncService.appGroupId, 'group.com.qiblatime.shared');
    expect(WidgetSyncService.prayerTimelineKey, 'ios_prayer_timeline_v1');
    expect(stored, timeline);
    expect(widgetRead, contains('"decodedPrayerCount":42'));
    expect(methods, [
      'setAppGroupId',
      'getWidgetData',
      'saveWidgetData',
      'getWidgetData',
      'updateWidget',
      'getWidgetData',
      'getWidgetData',
      'updateWidget',
      'getWidgetData',
      'getWidgetData',
    ]);
  });

  test('iOS widget reads the App Group and key written by Flutter', () {
    final widgetSource =
        File('ios/QiblaTimeWidget/QiblaTimeWidget.swift').readAsStringSync();
    final appEntitlements =
        File('ios/Runner/Runner.entitlements').readAsStringSync();
    final widgetEntitlements = File(
      'ios/QiblaTimeWidget/QiblaTimeWidget.entitlements',
    ).readAsStringSync();
    final project =
        File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();

    expect(widgetSource, contains('"group.com.qiblatime.shared"'));
    expect(widgetSource, contains('"ios_prayer_timeline_v1"'));
    expect(widgetSource, contains('"ios_widget_read_diagnostic_v1"'));
    expect(widgetSource, contains('UserDefaults(suiteName: appGroup)'));
    expect(appEntitlements, contains(WidgetSyncService.appGroupId));
    expect(widgetEntitlements, contains(WidgetSyncService.appGroupId));
    expect(
        widgetSource, contains('StaticConfiguration(kind: "QiblaTimeWidget"'));
    expect(widgetSource, contains('"decodedPrayerCount": prayers.count'));
    expect(project, contains('QiblaTimeWidget.appex in Embed App Extensions'));
    expect(project, contains('DEVELOPMENT_TEAM = 4XJTFN47FF'));
  });
}
