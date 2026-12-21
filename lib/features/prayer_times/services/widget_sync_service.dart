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
  static const androidWidgetName = 'PrayerWidgetProvider';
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
    await _ensureAppGroupConfigured();
    final current = await HomeWidget.getWidgetData<String>(prayerTimelineKey);
    if (current != json) {
      await HomeWidget.saveWidgetData<String>(prayerTimelineKey, json);
    }
    await HomeWidget.updateWidget(iOSName: iOSWidgetName);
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
        HomeWidget.setAppGroupId(appGroupId).then<void>((_) {});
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
