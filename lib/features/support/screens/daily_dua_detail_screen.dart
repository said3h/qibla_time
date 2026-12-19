import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/locale_controller.dart';
import '../../../core/theme/app_theme.dart';
import '../services/dua_service.dart';

class DailyDuaDetailScreen extends ConsumerWidget {
  const DailyDuaDetailScreen({super.key, required this.duaId});

  final String duaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = QiblaThemes.current;
    final languageCode = ref.watch(currentLanguageCodeProvider);
    final duas = ref.watch(allDuasProvider);

    return Scaffold(
      backgroundColor: tokens.bgPage,
      appBar: AppBar(
        backgroundColor: tokens.bgPage,
        foregroundColor: tokens.textPrimary,
        title: Text(
          duas.valueOrNull
                  ?.where((dua) => dua.id == duaId)
                  .firstOrNull
                  ?.title ??
              '',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: SafeArea(
        top: false,
        child: duas.when(
          loading: () => Center(
            child: CircularProgressIndicator(color: tokens.primary),
          ),
          error: (_, __) => Center(
            child: Icon(Icons.error_outline, color: tokens.primary, size: 32),
          ),
          data: (items) {
            final matches = items.where((dua) => dua.id == duaId);
            if (matches.isEmpty) {
              return Center(
                child: Icon(Icons.menu_book_outlined,
                    color: tokens.textSecondary, size: 32),
              );
            }
            final dua = matches.first;
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Directionality(
                    textDirection: TextDirection.rtl,
                    child: Text(
                      dua.arabicText,
                      textAlign: TextAlign.center,
                      style: tokens.arabicTextStyle(
                        fontSize: 30,
                        height: 1.9,
                      ),
                    ),
                  ),
                  if (dua.transliteration.trim().isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      dua.transliteration,
                      textAlign: TextAlign.center,
                      style: tokens.transliterationTextStyle(
                        fontSize: 14,
                        height: 1.6,
                      ),
                    ),
                  ],
                  if (dua.translation.trim().isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      dua.translation,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'DMSans',
                        fontSize: 16,
                        height: 1.7,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ],
                  if ((dua.reference ?? '').trim().isNotEmpty ||
                      (dua.source ?? '').trim().isNotEmpty) ...[
                    const SizedBox(height: 28),
                    Divider(color: tokens.border),
                    if ((dua.reference ?? '').trim().isNotEmpty)
                      _MetadataLine(
                        label: _localizedLabel(languageCode, reference: true),
                        value: dua.reference!,
                        tokens: tokens,
                      ),
                    if ((dua.source ?? '').trim().isNotEmpty)
                      _MetadataLine(
                        label: _localizedLabel(languageCode, reference: false),
                        value: dua.source!,
                        tokens: tokens,
                      ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  static String _localizedLabel(String language, {required bool reference}) {
    final labels = switch (language) {
      'ar' => ('المرجع', 'المصدر'),
      'de' => ('Nachweis', 'Quelle'),
      'en' => ('Reference', 'Source'),
      'es' => ('Referencia', 'Fuente'),
      'fr' => ('Référence', 'Source'),
      'id' => ('Referensi', 'Sumber'),
      'it' => ('Riferimento', 'Fonte'),
      'nl' => ('Referentie', 'Bron'),
      'pt' => ('Referência', 'Fonte'),
      'ru' => ('Источник хадиса', 'Источник'),
      'tr' => ('Kaynakça', 'Kaynak'),
      _ => ('Reference', 'Source'),
    };
    return reference ? labels.$1 : labels.$2;
  }
}

class _MetadataLine extends StatelessWidget {
  const _MetadataLine({
    required this.label,
    required this.value,
    required this.tokens,
  });

  final String label;
  final String value;
  final QiblaTokens tokens;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 92,
              child: Text(label,
                  style: TextStyle(fontSize: 12, color: tokens.textSecondary)),
            ),
            Expanded(
              child: Text(value,
                  style: TextStyle(fontSize: 12, color: tokens.textPrimary)),
            ),
          ],
        ),
      );
}
