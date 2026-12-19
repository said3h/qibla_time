class HijriDateParts {
  const HijriDateParts({required this.month, required this.day});

  final int month;
  final int day;
}

class DailyDuaSpecialDates {
  DailyDuaSpecialDates._();

  static const ramadanIftarDuaId = 'hisn_fasting_176';
  static const laylatAlQadrDuaId = 'night_4';

  static String? duaIdForHijriDate(HijriDateParts date) {
    if (date.month != 9 || date.day < 1 || date.day > 30) return null;
    if (date.day >= 21) return laylatAlQadrDuaId;
    return ramadanIftarDuaId;
  }

  static Map<String, String> buildDateIndex({
    required DateTime startDate,
    required int daysAhead,
    required HijriDateParts Function(DateTime date) hijriDateFor,
  }) {
    if (daysAhead < 0) {
      throw ArgumentError.value(daysAhead, 'daysAhead');
    }

    final start = DateTime(startDate.year, startDate.month, startDate.day);
    final overrides = <String, String>{};
    for (var offset = 0; offset < daysAhead; offset++) {
      final date = DateTime(start.year, start.month, start.day + offset);
      final duaId = duaIdForHijriDate(hijriDateFor(date));
      if (duaId != null) overrides[civilDateKey(date)] = duaId;
    }
    return Map.unmodifiable(overrides);
  }

  static String civilDateKey(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}
