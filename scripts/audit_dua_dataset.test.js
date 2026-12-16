const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const { audit, normalizeArabic } = require('./audit_dua_dataset');

test('comparison strips marks without merging different Arabic letters', () => {
  assert.equal(normalizeArabic('بِسْمِ اللَّهِ'), normalizeArabic('بسم الله'));
  assert.notEqual(normalizeArabic('أ'), normalizeArabic('ا'));
});

test('finds nested translation gaps and copies without changing input', () => {
  const entries = [{ id: 'test', arabicText: 'نص', translations: {
    en: { translation: 'English content' }, es: { translation: 'English content' },
  } }];
  const original = JSON.stringify(entries);
  const result = audit(entries);
  assert.deepEqual(result.copiesOfEnglish.es.translation, ['test']);
  assert.ok(result.missing.some(m => m.field === 'fr.translation'));
  assert.equal(JSON.stringify(entries), original);
});

test('detects duplicates, inconsistent counts and editorial candidates', () => {
  const entries = [
    { id: 'a', arabicText: 'بِسْمِ', count: 1, translations: { en: { count: 3,
      translation: '[Recite three times before sleeping every night]' } } },
    { id: 'b', arabicText: 'بسم' },
  ];
  const result = audit(entries);
  assert.deepEqual(result.normalizedArabic, [['a', 'b']]);
  assert.deepEqual(result.exactArabic, []);
  assert.ok(result.inconsistent.some(m => m.field === 'en.count'));
  assert.ok(result.editorialCandidates.length > 0);
});

test('real dataset has unique IDs and no new English copies or Arabic duplicate groups', () => {
  const entries = JSON.parse(fs.readFileSync(path.join(__dirname, '../assets/data/duas_multilang.json'), 'utf8'));
  const baseline = JSON.parse(fs.readFileSync(path.join(__dirname, 'dua_dataset_audit_report.json'), 'utf8'));
  const result = audit(entries);
  assert.deepEqual(result.duplicateIds, []);
  // Existing issues remain visible in the report; prevent adding new ones.
  for (const ids of result.normalizedArabic) {
    assert.ok(baseline.normalizedArabic.some(group => ids.every(id => group.includes(id))), ids.join(', '));
  }
  for (const [locale, fields] of Object.entries(result.copiesOfEnglish)) {
    for (const field of ['translation', 'title']) {
      for (const id of fields[field]) assert.ok(baseline.copiesOfEnglish[locale][field].includes(id), `${id}:${locale}.${field}`);
    }
  }
});

test('French bodies stay translated independently of the regenerated baseline', () => {
  const entries = JSON.parse(fs.readFileSync(path.join(__dirname, '../assets/data/duas_multilang.json'), 'utf8'));
  const result = audit(entries);
  assert.deepEqual(result.copiesOfEnglish.fr.translation, []);
  for (const entry of entries) {
    assert.ok(entry.translations?.fr?.translation?.trim(), `${entry.id}:fr.translation`);
  }
});
