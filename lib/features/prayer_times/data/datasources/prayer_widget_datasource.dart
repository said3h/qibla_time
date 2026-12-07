import 'dart:convert';

import '../../../../core/localization/locale_controller.dart';
import '../../domain/entities/prayer_name.dart';
import '../../domain/entities/prayer_schedule.dart';
import '../../domain/usecases/get_next_prayer_info.dart';
import '../../services/widget_sync_service.dart';

class PrayerWidgetDataSource {
  PrayerWidgetDataSource({
    WidgetSyncService? widgetSyncService,
    GetNextPrayerInfoUseCase? nextPrayerInfoUseCase,
  })  : _widgetSyncService = widgetSyncService ?? WidgetSyncService(),
        _nextPrayerInfoUseCase =
            nextPrayerInfoUseCase ?? const GetNextPrayerInfoUseCase();

  final WidgetSyncService _widgetSyncService;
  final GetNextPrayerInfoUseCase _nextPrayerInfoUseCase;

  bool get needsUpcomingSchedules => _widgetSyncService.supportsPrayerTimeline;

  Future<void> sync(
    PrayerSchedule schedule, {
    Iterable<PrayerSchedule> upcoming = const [],
  }) async {
    if (needsUpcomingSchedules) {
      await _widgetSyncService.syncPrayerTimeline(
        encodePrayerWidgetTimeline(
          [schedule, ...upcoming],
          AppLocaleController.effectiveLanguageCode(),
        ),
      );
      return;
    }

    final nextPrayer = _nextPrayerInfoUseCase.call(schedule);
    if (nextPrayer == null) {
      return;
    }

    await _widgetSyncService.syncNextPrayer(
      PrayerSnapshot(
        name: nextPrayer.prayer
            .localizedDisplayName(AppLocaleController.effectiveLanguageCode())
            .toUpperCase(),
        timeLabel: _widgetTimeLabel(nextPrayer.time),
        countdownLabel:
            '${nextPrayer.remaining.inHours}h ${nextPrayer.remaining.inMinutes.remainder(60)}m',
        themeKey: nextPrayer.prayer.key,
      ),
    );
  }
}

/// Snapshot uses the exact wall-clock label calculated by the app and an
/// absolute timestamp for WidgetKit to switch to the next prayer.
String encodePrayerWidgetTimeline(
  Iterable<PrayerSchedule> schedules,
  String languageCode,
) {
  final prayersByTime = <int, Map<String, Object>>{};
  for (final schedule in schedules) {
    for (final entry in schedule.times.entries) {
      final time = entry.value;
      prayersByTime.putIfAbsent(
          time.millisecondsSinceEpoch,
          () => {
                'name': entry.key.localizedDisplayName(languageCode),
                'timeLabel': _widgetTimeLabel(time),
                'timestampMs': time.millisecondsSinceEpoch,
              });
    }
  }
  final timestamps = prayersByTime.keys.toList()..sort();
  return jsonEncode(
      [for (final timestamp in timestamps) prayersByTime[timestamp]]);
}

String _widgetTimeLabel(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
