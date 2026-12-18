import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qibla_time/features/hadith/models/hadith.dart';
import 'package:qibla_time/features/hadith/screens/hadith_detail_screen.dart';
import 'package:qibla_time/features/hadith/services/hadith_service.dart';
import 'package:qibla_time/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late Map<String, dynamic> nawawi2;
  const spanishCredit = 'Fuente: HadeethEnc.com · Versión: v1.21.0';
  final detailsScroll = find
      .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
      .first;

  setUpAll(() {
    final raw =
        File('assets/data/hadiths_multilang_v2.json').readAsStringSync();
    nawawi2 = (jsonDecode(raw) as List)
        .cast<Map<String, dynamic>>()
        .firstWhere((entry) => entry['id'] == 80202);
  });

  test('credits follow the exact translation selected, including fallback', () {
    final item = HadithMultilenguaje.fromJson(nawawi2);
    final translations = nawawi2['translations'] as Map<String, dynamic>;
    final spanishSource = translations['es'] as Map<String, dynamic>;

    expect(item.getHadith('es').translation, spanishSource['text']);
    expect(item.getHadith('es').hadeethEncVersion, 'v1.21.0');
    expect(item.toHadith('fr').hadeethEncVersion, 'v1.16.0');
    expect(item.getHadith('en').hadeethEncVersion, isNull);
    expect(item.getHadith('zz', fallbackLanguage: 'de').hadeethEncVersion,
        'v1.47.0');
    expect(
        item
            .getHadith('es')
            .copyWithTranslation('Other text')
            .hadeethEncVersion,
        isNull);
  });

  test('uncorroborated or empty translations do not get attribution', () {
    for (final fields in [
      {'text': 'A translation', 'source_version': 'v1.21.0'},
      {'text': 'A translation', 'source': 'HadeethEnc'},
      {'text': '', 'source': 'HadeethEnc', 'source_version': 'v1.21.0'},
      {
        'text': 'A translation',
        'source': 'Other provider',
        'source_version': 'v1.21.0',
      },
    ]) {
      expect(HadithTranslation.fromJson(fields).hadeethEncVersion, isNull);
    }
  });

  Future<void> openDetails(
      WidgetTester tester, Hadith hadith, String lang) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        hadithServiceProvider.overrideWithValue(_TestHadithService()),
      ],
      child: MaterialApp(
        locale: Locale(lang),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: HadithDetailScreen(hadith: hadith),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('Nawawi 2 shows the Spanish credit below the unchanged text',
      (tester) async {
    final item = HadithMultilenguaje.fromJson(nawawi2).getHadith('es');

    await openDetails(tester, item, 'es');

    final translation = find.byWidgetPredicate(
      (widget) => widget is SelectableText && widget.data == item.translation,
    );
    final credit = find.text(spanishCredit);
    await tester.scrollUntilVisible(translation, 300,
        scrollable: detailsScroll);
    await tester.scrollUntilVisible(credit, 300, scrollable: detailsScroll);
    expect(translation, findsOneWidget);
    expect(credit, findsOneWidget);
    expect(tester.getTopLeft(credit).dy,
        greaterThan(tester.getBottomLeft(translation).dy));
  });

  testWidgets('a translation without a confirmed source has no credit',
      (tester) async {
    final item = HadithMultilenguaje.fromJson(nawawi2).getHadith('en');

    await openDetails(tester, item, 'en');

    final translation = find.byWidgetPredicate(
      (widget) => widget is SelectableText && widget.data == item.translation,
    );
    await tester.scrollUntilVisible(translation, 300,
        scrollable: detailsScroll);
    expect(translation, findsOneWidget);
    expect(find.textContaining('HadeethEnc.com'), findsNothing);
  });
}

class _TestHadithService extends HadithService {
  _TestHadithService() : super(initialLanguageCode: 'es');

  @override
  Future<bool> isFavorite(int hadithId) async => false;
}
