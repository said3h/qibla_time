import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:qibla_time/features/support/models/dua_model.dart';
import 'package:qibla_time/features/support/services/daily_dua_rotation.dart';
import 'package:qibla_time/features/support/services/dua_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late List<DuaMultilenguaje> pool;

  setUpAll(() {
    final raw = File('assets/data/duas_multilang.json').readAsStringSync();
    final entries = (jsonDecode(raw) as List<dynamic>)
        .map((item) => DuaMultilenguaje.fromJson(item as Map<String, dynamic>));
    pool = DailyDuaRotation.eligiblePool(entries);
  });

  test('selects only complete short duas and sorts them stably', () {
    expect(pool, hasLength(84));
    expect(
      pool.map((dua) => dua.id).toList(),
      orderedEquals(pool.map((dua) => dua.id).toList()..sort()),
    );
    for (final dua in pool) {
      for (final language in DailyDuaRotation.supportedLanguages) {
        final content = dua.translations[language]!;
        expect(content.arabicText.runes.length,
            lessThanOrEqualTo(DailyDuaRotation.maxArabicCharacters));
        expect(content.translation.runes.length,
            lessThanOrEqualTo(DailyDuaRotation.maxTranslationCharacters));
        expect(content.reference, isNotEmpty);
        expect(content.source, isNotEmpty);
        expect(content.parts, isEmpty);
      }
    }
  });

  test('returns the same dua for the same calendar date and locale', () {
    final day = DateTime(2026, 12, 19, 23, 58);
    final id = DailyDuaRotation.forDate(day, pool).id;

    expect(DailyDuaRotation.forDate(DateTime(2026, 12, 19), pool).id, id);
    expect(DailyDuaRotation.forDate(day, pool).id, id);
  });

  test('does not repeat until every entry in the cycle has been used', () {
    final ids = List.generate(
      pool.length,
      (offset) => DailyDuaRotation.forDate(
        DateTime.utc(2026, 1, 1).add(Duration(days: offset)),
        pool,
      ).id,
    );

    expect(ids.toSet(), hasLength(pool.length));
    expect(
      DailyDuaRotation.forDate(DateTime.utc(2026, 1, 1), pool).id,
      DailyDuaRotation.forDate(
        DateTime.utc(2026, 1, 1).add(Duration(days: pool.length)),
        pool,
      ).id,
    );
  });

  test('locale changes text but never changes the date-selected dua', () {
    final selected = DailyDuaRotation.forDate(DateTime(2026, 12, 19), pool);
    final cycles = {
      for (final language in DailyDuaRotation.supportedLanguages)
        language: DailyDuaRotation.localizedWidgetCycle(pool, language),
    };

    for (final cycle in cycles.values) {
      expect(cycle.map((item) => item['id']), contains(selected.id));
      expect(cycle, hasLength(pool.length));
      expect(
        cycle.map((item) => item['id']).toList(),
        cycles['en']!.map((item) => item['id']).toList(),
      );
    }
    expect(cycles['es']!.first['translation'],
        isNot(cycles['en']!.first['translation']));
  });

  test('widget payload keeps full localized text and its source metadata',
      () async {
    final payload = jsonDecode(
      await DuaService(initialLanguageCode: 'es').loadDailyWidgetCycleJson(),
    ) as List<dynamic>;

    expect(payload, hasLength(pool.length));
    for (final item in payload.cast<Map<String, dynamic>>()) {
      expect(item['arabicText'], isNotEmpty);
      expect(item['translation'], isNotEmpty);
      expect(item['source'], isNotEmpty);
      expect(item['reference'], isNotEmpty);
    }
  });
}
