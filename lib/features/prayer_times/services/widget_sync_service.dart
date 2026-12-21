import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../../../core/localization/locale_controller.dart';
import '../../support/services/dua_service.dart';

class WidgetSyncService {
  static const appGroupId = 'group.com.qiblatime.shared';
  static const iOSWidgetName = 'QiblaTimeWidget';
  static const prayerTimelineKey = 'ios_prayer_timeline_v1';
  static const dailyDuaScheduleKey = 'daily_dua_schedule_v2';
  static const widgetReadDiagnosticKey = 'ios_widget_read_diagnostic_v1';
  static const androidWidgetName = 'PrayerWidgetProvider';
  static final lastPrayerTimelineSync = ValueNotifier<String?>(null);
  Future<void>? _appGroupConfiguration;

  Future<void> configure() async {
    await _ensureAppGroupConfigured();
    await syncDailyDuaSchedule(AppLocaleController.effectiveLanguageCode());
  }

  Future<void> syncDailyDuaSchedule(String languageCode) async {
    await _ensureAppGroupConfigured();
    final json = await DuaService(initialLanguageCode: languageCode)
        .loadDailyWidgetScheduleJson(languageCode: languageCode);
    final current = await HomeWidget.getWidgetData<String>(dailyDuaScheduleKey);
    if (current != json) {
      await HomeWidget.saveWidgetData<String>(dailyDuaScheduleKey, json);
    }
    await HomeWidget.updateWidget(
      iOSName: iOSWidgetName,
      androidName: androidWidgetName,
    );
  }

  bool get supportsPrayerTimeline =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> syncPrayerTimeline(String json) async {
    final startedAt = DateTime.now();
    try {
      await _ensureAppGroupConfigured();
      final decoded = jsonDecode(json);
      if (decoded is! List || decoded.isEmpty) {
        throw const FormatException(
            'Prayer widget timeline is empty or invalid');
      }
      final firstPrayer = decoded.first;
      if (firstPrayer is! Map<String, dynamic> ||
          firstPrayer['name'] is! String ||
          firstPrayer['timeLabel'] is! String ||
          firstPrayer['timestampMs'] is! int) {
        throw const FormatException(
            'Prayer widget timeline has an invalid entry');
      }

      final current = await HomeWidget.getWidgetData<String>(prayerTimelineKey);
      if (current != json) {
        final saved =
            await HomeWidget.saveWidgetData<String>(prayerTimelineKey, json);
        if (saved != true) {
          throw StateError(
              'HomeWidget did not confirm the prayer timeline write');
        }
      }
      final readBack =
          await HomeWidget.getWidgetData<String>(prayerTimelineKey);
      if (readBack != json) {
        throw StateError(
            'Prayer timeline read-back did not match the written payload');
      }
      final reloaded = await HomeWidget.updateWidget(iOSName: iOSWidgetName);
      if (reloaded != true) {
        throw StateError('WidgetCenter did not confirm a timeline reload');
      }
      lastPrayerTimelineSync.value =
          'App Group read-back OK; ${decoded.length} prayers; '
          'next ${firstPrayer['name']} ${firstPrayer['timeLabel']}; '
          'written ${startedAt.toIso8601String()}; WidgetCenter reload OK.';
    } catch (error) {
      lastPrayerTimelineSync.value =
          'Sync failed at ${startedAt.toIso8601String()}: $error';
      rethrow;
    }
  }

  Future<String?> readWidgetExtensionDiagnostic() async {
    await _ensureAppGroupConfigured();
    return HomeWidget.getWidgetData<String>(widgetReadDiagnosticKey);
  }

  Future<void> syncNextPrayer(PrayerSnapshot snapshot) async {
    await _ensureAppGroupConfigured();
    await Future.wait([
      HomeWidget.saveWidgetData<String>('next_prayer_name', snapshot.name),
      HomeWidget.saveWidgetData<String>('next_prayer_time', snapshot.timeLabel),
      HomeWidget.saveWidgetData<String>(
          'next_prayer_countdown', snapshot.countdownLabel),
      HomeWidget.saveWidgetData<String>('next_prayer_theme', snapshot.themeKey),
    ]);
    await HomeWidget.updateWidget(
      iOSName: iOSWidgetName,
      androidName: androidWidgetName,
    );
  }

  Future<void> _ensureAppGroupConfigured() async {
    final configuration = _appGroupConfiguration ??=
        HomeWidget.setAppGroupId(appGroupId).then<void>((result) {
      if (result != true) {
        throw StateError('HomeWidget did not confirm App Group configuration');
      }
    });
    try {
      await configuration;
    } catch (_) {
      _appGroupConfiguration = null;
      rethrow;
    }
  }
}

class PrayerSnapshot {
  const PrayerSnapshot({
    required this.name,
    required this.timeLabel,
    required this.countdownLabel,
    required this.themeKey,
  });

  final String name;
  final String timeLabel;
  final String countdownLabel;
  final String themeKey;
}

final widgetSyncServiceProvider = Provider<WidgetSyncService>((ref) {
  return WidgetSyncService();
});
