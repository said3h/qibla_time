// Read-only dataset audit. Reports are written outside bundled assets.
const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');

const languages = ['ar', 'en', 'es', 'fr', 'de', 'id', 'it', 'nl', 'pt', 'ru', 'tr'];
const text = value => typeof value === 'string' ? value.trim() : '';
const normalizeText = value => text(value).normalize('NFKC').replace(/\s+/gu, ' ').toLowerCase();
// Comparison only: do not rewrite Arabic or conflate different letters/hamzas.
const normalizeArabic = value => text(value).normalize('NFKC')
  .replace(/[\p{M}\p{P}\p{Z}\s\u0640\u200B-\u200F\u202A-\u202E\u2066-\u2069]/gu, '');

function groups(entries, keyOf) {
  const grouped = new Map();
  for (const entry of entries) {
    const key = keyOf(entry);
    if (!key) continue;
    grouped.set(key, [...(grouped.get(key) || []), entry.id]);
  }
  return [...grouped.values()].filter(ids => ids.length > 1);
}

function audit(entries) {
  if (!Array.isArray(entries)) throw new Error('Expected an array of duas');
  const missing = [];
  const inconsistent = [];
  const editorialCandidates = [];
  const copiesOfEnglish = Object.fromEntries(languages.filter(l => l !== 'en' && l !== 'ar')
    .map(l => [l, { title: [], translation: [] }]));
  const categories = {};
  const editorial = /\b(?:recite|narrated by|editor(?:ial)?|graded|authenticity|translator.s note)\b|https?:\/\/|\[[^\]]{30,}\]/iu;
  for (const entry of entries) {
    for (const field of ['id', 'arabicText', 'transliteration', 'reference']) {
      if (!text(entry[field])) missing.push({ id: entry.id, field });
    }
    if (!Number.isInteger(entry.count) || entry.count < 1) {
      inconsistent.push({ id: entry.id, field: 'count', value: entry.count });
    }
    const category = text(entry.translations?.es?.category) || '(missing)';
    categories[category] = (categories[category] || 0) + 1;
    const visibleFields = { arabicText: entry.arabicText, transliteration: entry.transliteration,
      reference: entry.reference };
    for (const language of languages) {
      const localized = entry.translations?.[language];
      for (const field of ['title', 'translation', 'category', 'source', 'reference']) {
        if (!text(localized?.[field])) missing.push({ id: entry.id, field: `${language}.${field}` });
        visibleFields[`${language}.${field}`] = localized?.[field];
      }
      if (localized && localized.count !== entry.count) {
        inconsistent.push({ id: entry.id, field: `${language}.count`,
          value: localized.count, expected: entry.count });
      }
      if (localized && normalizeText(localized.reference) !== normalizeText(entry.reference)) {
        inconsistent.push({ id: entry.id, field: `${language}.reference`,
          value: localized.reference, expected: entry.reference });
      }
      if (copiesOfEnglish[language]) {
        for (const field of ['title', 'translation']) {
          const value = normalizeText(localized?.[field]);
          if (value && value === normalizeText(entry.translations?.en?.[field])) {
            copiesOfEnglish[language][field].push(entry.id);
          }
        }
      }
    }
    for (const [field, value] of Object.entries(visibleFields)) {
      if (editorial.test(text(value))) editorialCandidates.push({ id: entry.id, field, text: value });
    }
  }
  return {
    total: entries.length, categories,
    duplicateIds: groups(entries, e => text(e.id)),
    exactArabic: groups(entries, e => text(e.arabicText)),
    normalizedArabic: groups(entries, e => normalizeArabic(e.arabicText)),
    equivalentEnglishCandidates: groups(entries, e => normalizeText(e.translations?.en?.translation)),
    copiesOfEnglish, missing, inconsistent, editorialCandidates,
  };
}

function markdown(report, entries) {
  const countDifferences = report.inconsistent.filter(x => x.field.endsWith('count'));
  const referenceDifferences = report.inconsistent.filter(x => x.field.endsWith('reference'));
  const numberedDifferences = referenceDifferences.filter(x =>
    JSON.stringify(String(x.value).match(/\d+/g)) !== JSON.stringify(String(x.expected).match(/\d+/g)));
  const lines = ['# Auditoria de Duas', '',
    `Dataset: assets/data/duas_multilang.json. Total: ${report.total}.`,
    `SHA-256: ${report.sha256}`, '',
    '## Alcance y limites', '',
    'No se ha modificado el dataset. Comparacion mecanica, no certificacion religiosa ni revision de fuentes externas.',
    'Coincidir con ingles indica traduccion pendiente probable; nombres propios pueden coincidir legitimamente.',
    'El arabe normalizado solo se usa para comparar. No elimina diferencias entre letras o hamzas.',
    'Las referencias se comprueban por presencia y coherencia interna, no por autenticidad.',
    'Los candidatos editoriales requieren lectura humana; no deben borrarse automaticamente.', '',
    '## Hallazgos confirmados y precauciones', '',
    `- ${report.missing.length} campos vacios: consultar detalle; actualmente son transliteraciones.`,
    `- ${countDifferences.length} diferencias de contador por idioma. El modelo conserva el count localizado si existe (dua_model.dart, fromJson/getDua). No se asume que el valor comun sea correcto.`,
    `- ${referenceDifferences.length} diferencias textuales de referencia; ${numberedDifferences.length} cambian tambien la secuencia de numeros. Las otras pueden ser solo traducciones del nombre de la fuente. No son ${referenceDifferences.length} errores religiosos confirmados.`,
    '- hisn_fasting_184 / en.translation: la expresion "the angels recite their prayers upon you" es parte del contenido, no una orden editorial. Falso positivo revisado; conservar.',
    '- El test dua_dataset_smoke_test.dart solo exige campos no vacios y un minimo de entradas. No verifica el idioma real.',
    '- DuaService acepta cualquier traduccion no vacia; por ello las copias inglesas se muestran como contenido localizado, sin activar fallback.',
    '- Favoritos: dua_screen.dart y dua_category_detail_screen.dart usan dua.id. Borrar duplicados sin migracion puede ocultar favoritos guardados.',
    '- Esta auditoria no detecta toda equivalencia semantica ni garantiza calidad en traducciones distintas del ingles.',
    '- Los tests del script comparan con este informe como baseline. Regenerarlo actualiza el baseline: revisar el diff antes de aceptar nuevos hallazgos.', '',
    '## Prioridad', '',
    '1. Revisar y traducir las copias inglesas en espanol, contrastando arabe y fuente.',
    '2. Completar el resto de idiomas por lotes revisados; no tratar campos poblados como traducciones verificadas.',
    '3. Revisar contexto de duplicados. Conservar IDs hasta decidir aliases/migracion de favoritos.',
    '4. Revisar manualmente sleep_4, food_5, mosque_5, protection_3 y protection_5; siguen intactos.', '',
    '## Categorias (clave de la traduccion es)', '',
    ...Object.entries(report.categories).map(([key, count]) => `- ${key}: ${count}`), '',
    '## Traducciones identicas al ingles', '',
    '| Idioma | Cuerpos | Titulos |', '| --- | ---: | ---: |',
    ...Object.entries(report.copiesOfEnglish).map(([l, fields]) =>
      `| ${l} | ${fields.translation.length} | ${fields.title.length} |`), '',
  ];
  for (const key of ['duplicateIds', 'exactArabic', 'normalizedArabic', 'equivalentEnglishCandidates']) {
    lines.push(`## ${key}`, '');
    lines.push(...(report[key].length ? report[key].map(ids => ids.join(' / ')) : ['Ninguno.']), '');
  }
  lines.push('## Detalle de parejas con arabe normalizado coincidente', '');
  for (const ids of report.normalizedArabic) {
    for (const id of ids) {
      const entry = entries.find(e => e.id === id);
      lines.push(`- ${id}: categoria ${entry.translations?.es?.category}; referencia ${entry.reference}; count ${entry.count}.`);
    }
    lines.push('');
  }
  for (const [language, fields] of Object.entries(report.copiesOfEnglish)) {
    lines.push(`## IDs pendientes de revision: ${language}`, '');
    for (const field of ['translation', 'title']) lines.push(`### ${field}`, '', fields[field].join(', ') || 'Ninguno.', '');
  }
  for (const key of ['missing', 'inconsistent', 'editorialCandidates']) {
    lines.push(`## ${key} (${report[key].length})`, '', '```json', JSON.stringify(report[key], null, 2), '```', '');
  }
  return lines.join('\n');
}

if (require.main === module) {
  const root = path.resolve(__dirname, '..');
  const raw = fs.readFileSync(path.join(root, 'assets/data/duas_multilang.json'), 'utf8');
  const entries = JSON.parse(raw);
  const report = { sha256: crypto.createHash('sha256').update(raw).digest('hex'), ...audit(entries) };
  fs.writeFileSync(path.join(__dirname, 'dua_dataset_audit_report.json'), `${JSON.stringify(report, null, 2)}\n`);
  fs.writeFileSync(path.join(__dirname, 'dua_dataset_audit_report.md'), markdown(report, entries));
  console.log(JSON.stringify({ total: report.total, categories: Object.keys(report.categories).length,
    duplicates: report.normalizedArabic, copies: Object.fromEntries(Object.entries(report.copiesOfEnglish)
      .map(([l, v]) => [l, v.translation.length])), missing: report.missing.length,
    inconsistent: report.inconsistent.length, editorialCandidates: report.editorialCandidates.length }, null, 2));
}

module.exports = { audit, normalizeArabic };
