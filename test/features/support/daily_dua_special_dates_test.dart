import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hijri/hijri_calendar.dart';
import 'package:qibla_time/features/support/models/dua_model.dart';
import 'package:qibla_time/features/support/services/daily_dua_rotation.dart';
import 'package:qibla_time/features/support/services/daily_dua_special_dates.dart';
import 'package:qibla_time/features/support/services/dua_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<DuaMultilenguaje> pool;
  late Map<String, DuaMultilenguaje> allById;

  setUpAll(() {
    final raw = File('assets/data/duas_multilang.json').readAsStringSync();
    final entries = (jsonDecode(raw) as List<dynamic>)
        .map((item) => DuaMultilenguaje.fromJson(item as Map<String, dynamic>))
        .toList();
    pool = DailyDuaRotation.eligiblePool(entries);
    allById = {for (final entry in entries) entry.id: entry};
  });

  test('Ramadan uses the existing iftar dua, then Laylat al-Qadr wording', () {
    expect(
      DailyDuaSpecialDates.duaIdForHijriDate(
        const HijriDateParts(month: 9, day: 1),
      ),
      DailyDuaSpecialDates.ramadanIftarDuaId,
    );
    expect(
      DailyDuaSpecialDates.duaIdForHijriDate(
        const HijriDateParts(month: 9, day: 20),
      ),
      DailyDuaSpecialDates.ramadanIftarDuaId,
    );
    expect(
      DailyDuaSpecialDates.duaIdForHijriDate(
        const HijriDateParts(month: 9, day: 21),
      ),
      DailyDuaSpecialDates.laylatAlQadrDuaId,
    );
    expect(
      DailyDuaSpecialDates.duaIdForHijriDate(
        const HijriDateParts(month: 9, day: 30),
      ),
      DailyDuaSpecialDates.laylatAlQadrDuaId,
    );
  });

  test('Friday, Ashura, Eid, and Arafah have no fabricated override', () {
    for (final date in const [
      HijriDateParts(month: 1, day: 10), // Ashura
      HijriDateParts(month: 10, day: 1), // Eid al-Fitr
      HijriDateParts(month: 12, day: 9), // Arafah
      HijriDateParts(month: 12, day: 10), // Eid al-Adha
      HijriDateParts(month: 6, day: 5), // Ordinary Friday
    ]) {
      expect(DailyDuaSpecialDates.duaIdForHijriDate(date), isNull);
    }
  });

  test('a real Friday outside Ramadan keeps the normal rotation', () {
    final friday = DateTime(2026, 12, 25);
    expect(friday.weekday, DateTime.friday);
    final hijri = HijriCalendar.fromDate(friday);
    expect(
      DailyDuaSpecialDates.duaIdForHijriDate(
        HijriDateParts(month: hijri.hMonth, day: hijri.hDay),
      ),
      isNull,
    );

    final regular = DailyDuaRotation.forDate(friday, pool);
    expect(DailyDuaRotation.forDate(friday, pool).id, regular.id);
  });

  test('approved event duas exist as complete, referenced dataset records', () {
    final iftar = allById[DailyDuaSpecialDates.ramadanIftarDuaId]!;
    final qadr = allById[DailyDuaSpecialDates.laylatAlQadrDuaId]!;

    for (final language in DailyDuaRotation.supportedLanguages) {
      for (final dua in [iftar, qadr]) {
        final localized = dua.translations[language]!;
        expect(localized.arabicText, isNotEmpty);
        expect(localized.translation, isNotEmpty);
        expect(localized.source, isNotEmpty);
        expect(localized.reference, isNotEmpty);
        expect(localized.parts, isEmpty);
      }
    }

    expect(qadr.translations['ar']!.arabicText, contains('كَرِيمٌ'));
    expect(qadr.translations['en']!.reference, 'At-Tirmidhi 3513');
    expect(iftar.translations['en']!.reference, 'Hisn al-Muslim 176');
  });

  test('date index follows local civil dates and omits unsupported events', () {
    final start = DateTime(2026, 3, 1);
    final index = DailyDuaSpecialDates.buildDateIndex(
      startDate: start,
      daysAhead: 5,
      hijriDateFor: (date) => switch (date.day) {
        1 => const HijriDateParts(month: 9, day: 20),
        2 => const HijriDateParts(month: 9, day: 21),
        3 => const HijriDateParts(month: 10, day: 1),
        4 => const HijriDateParts(month: 12, day: 9),
        _ => const HijriDateParts(month: 1, day: 10),
      },
    );

    expect(index, {
      '2026-03-01': DailyDuaSpecialDates.ramadanIftarDuaId,
      '2026-03-02': DailyDuaSpecialDates.laylatAlQadrDuaId,
    });
  });

  test('unmapped dates continue the normal deterministic rotation', () {
    final date = DateTime(2026, 12, 19);
    final regular = DailyDuaRotation.forDate(date, pool);
    final noSpecialId = DailyDuaSpecialDates.duaIdForHijriDate(
      const HijriDateParts(month: 12, day: 9),
    );
    final chosen = noSpecialId == null
        ? DailyDuaRotation.forDate(date, pool)
        : allById[noSpecialId]!;

    expect(chosen.id, regular.id);
  });

  test('widget schedule carries full localized special duas and date overrides',
      () async {
    final payload = jsonDecode(
      await DuaService(initialLanguageCode: 'es').loadDailyWidgetScheduleJson(
        languageCode: 'es',
        now: DateTime(2026, 1, 1),
        daysAhead: 800,
      ),
    ) as Map<String, dynamic>;
    final cycle =
        (payload['cycle'] as List<dynamic>).cast<Map<String, dynamic>>();
    final dateIds = payload['specialDateIds'] as Map<String, dynamic>;
    final items = payload['specialItems'] as Map<String, dynamic>;

    expect(cycle, hasLength(pool.length));
    expect(
        items.keys,
        containsAll([
          DailyDuaSpecialDates.ramadanIftarDuaId,
          DailyDuaSpecialDates.laylatAlQadrDuaId,
        ]));
    for (final item in items.values.cast<Map<String, dynamic>>()) {
      expect(item['arabicText'], isNotEmpty);
      expect(item['translation'], isNotEmpty);
      expect(item['source'], isNotEmpty);
      expect(item['reference'], isNotEmpty);
    }
    expect(dateIds.values, everyElement(isIn(items.keys)));
    expect(dateIds.values, contains(DailyDuaSpecialDates.ramadanIftarDuaId));
    expect(dateIds.values, contains(DailyDuaSpecialDates.laylatAlQadrDuaId));
    expect(dateIds.values, isNot(contains('eid_greeting')));
    expect(dateIds.values, isNot(contains('arafah_dua')));
  });
}
