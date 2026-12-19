import '../models/dua_model.dart';

class DailyDuaRotation {
  DailyDuaRotation._();

  static const supportedLanguages = <String>[
    'ar',
    'de',
    'en',
    'es',
    'fr',
    'id',
    'it',
    'nl',
    'pt',
    'ru',
    'tr',
  ];

  static const maxArabicCharacters = 70;
  static const maxTranslationCharacters = 100;
  static final DateTime cycleAnchor = DateTime.utc(2024, 1, 1);

  static List<DuaMultilenguaje> eligiblePool(
    Iterable<DuaMultilenguaje> duas,
  ) {
    final pool = duas.where(_isEligible).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    return List.unmodifiable(pool);
  }

  static int indexForDate(DateTime date, int cycleLength) {
    if (cycleLength <= 0) {
      throw ArgumentError.value(cycleLength, 'cycleLength');
    }
    final day = DateTime.utc(date.year, date.month, date.day)
        .difference(cycleAnchor)
        .inDays;
    return ((day % cycleLength) + cycleLength) % cycleLength;
  }

  static DuaMultilenguaje forDate(
    DateTime date,
    List<DuaMultilenguaje> pool,
  ) {
    if (pool.isEmpty) throw StateError('No eligible duas in rotation pool');
    return pool[indexForDate(date, pool.length)];
  }

  static List<Map<String, String>> localizedWidgetCycle(
    List<DuaMultilenguaje> pool,
    String languageCode,
  ) {
    return List.unmodifiable(
      pool.map((entry) => localizedWidgetDua(entry, languageCode)),
    );
  }

  static Map<String, String> localizedWidgetDua(
    DuaMultilenguaje entry,
    String languageCode,
  ) {
    final language = _normalizeLanguage(languageCode);
    final fallback = language == 'ar' ? 'es' : 'en';
    final dua = entry.getDua(language, fallbackLanguage: fallback);
    return Map.unmodifiable(<String, String>{
      'id': dua.id,
      'arabicText': dua.arabicText,
      'translation': dua.translation,
      'source': dua.source!,
      'reference': dua.reference!,
    });
  }

  static bool _isEligible(DuaMultilenguaje dua) {
    if (dua.translations.length < supportedLanguages.length) return false;
    for (final language in supportedLanguages) {
      final translation = dua.translations[language];
      if (translation == null ||
          translation.arabicText.trim().isEmpty ||
          translation.translation.trim().isEmpty ||
          translation.reference?.trim().isNotEmpty != true ||
          translation.source?.trim().isNotEmpty != true ||
          translation.parts.isNotEmpty ||
          translation.arabicText.runes.length > maxArabicCharacters ||
          translation.translation.runes.length > maxTranslationCharacters) {
        return false;
      }
    }
    return true;
  }

  static String _normalizeLanguage(String languageCode) {
    final language =
        languageCode.toLowerCase().replaceAll('-', '_').split('_').first;
    return supportedLanguages.contains(language) ? language : 'es';
  }
}
