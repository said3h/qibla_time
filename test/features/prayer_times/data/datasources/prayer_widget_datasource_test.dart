import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qibla_time/features/prayer_times/data/datasources/prayer_widget_datasource.dart';
import 'package:qibla_time/features/prayer_times/domain/entities/prayer_schedule.dart';

PrayerSchedule _schedule(int day) => PrayerSchedule(
      date: DateTime(2026, 12, day),
      fajr: DateTime(2026, 12, day, 6, 3),
      sunrise: DateTime(2026, 12, day, 8),
      dhuhr: DateTime(2026, 12, day, 13),
      asr: DateTime(2026, 12, day, 16, 42),
      maghrib: DateTime(2026, 12, day, 18),
      isha: DateTime(2026, 12, day, 20),
    );

void main() {
  test('widget payload is ordered, localized and omits sunrise and duplicates',
      () {
    final today = _schedule(7);
    final tomorrow = _schedule(8);
    final json = encodePrayerWidgetTimeline([tomorrow, today, tomorrow], 'ar');
    final events = jsonDecode(json) as List<dynamic>;
    expect(events, hasLength(10));
    expect(events.first, {
      'name': 'فجر',
      'timeLabel': '06:03',
      'timestampMs': today.fajr.millisecondsSinceEpoch,
    });
    expect(events[2]['timeLabel'], '16:42');
    expect(events[4]['timestampMs'], today.isha.millisecondsSinceEpoch);
    expect(events[5]['timestampMs'], tomorrow.fajr.millisecondsSinceEpoch);
    expect(events.last['timestampMs'], tomorrow.isha.millisecondsSinceEpoch);
  });
}
