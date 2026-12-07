import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

class WidgetSyncService {
  static const appGroupId = 'group.com.qiblatime.shared';
  static const iOSWidgetName = 'QiblaTimeWidget';
  static const prayerTimelineKey = 'ios_prayer_timeline_v1';
  static const androidWidgetName = 'PrayerWidgetProvider';

  Future<void> configure() async {
    await HomeWidget.setAppGroupId(appGroupId);
  }

  bool get supportsPrayerTimeline =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> syncPrayerTimeline(String json) async {
    final current = await HomeWidget.getWidgetData<String>(prayerTimelineKey);
    if (current == json) return;
    await HomeWidget.saveWidgetData<String>(prayerTimelineKey, json);
    await HomeWidget.updateWidget(iOSName: iOSWidgetName);
  }

  Future<void> syncNextPrayer(PrayerSnapshot snapshot) async {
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
