import assert from 'node:assert/strict';
import fs from 'node:fs/promises';
import path from 'node:path';
import { test } from 'node:test';
import { ES } from '../src/ui/es.js';
import { language, say, setLanguage } from '../src/ui/words.js';

const src = path.resolve(import.meta.dirname, '../src'), read = (f) => fs.readFile(path.join(src, f), 'utf8');

test('English stays as it is written', () => {
  setLanguage('en'); assert.equal(say('Play'), 'Play'); assert.equal(say('Home|bed'), 'Home');
  setLanguage('xx'); assert.equal(language(), 'en');
});

test('sentences with names and numbers in them', () => {
  setLanguage('es');
  for (const [en, es] of Object.entries({
    Play: 'Jugar', Home: 'Inicio', 'Home|bed': 'Casa', 'Welcome, News': 'Hola, News', // a player may be called like a button
    'On Home': 'En Home', "You've uncovered 1 area and found 3 places.": 'Descubriste 1 zona y encontraste 3 lugares.', "You've uncovered 1,204 areas here.": 'Descubriste 1,204 zonas aquí.',
    '1.2 MB of 300 MB, 12 s left': '1.2 MB de 300 MB, faltan 12 s', '1.2 MB of 300 MB': '1.2 MB de 300 MB', 'Version 0.8.0 is up to date.': 'La versión 0.8.0 está al día.',
    'Split screen runs Globe twice. This computer has a processor with 4 threads, 8 GB of memory and no separate graphics card, so it may run slowly.':
      'La pantalla dividida abre Globe dos veces. Esta computadora tiene un procesador de 4 hilos, 8 GB de memoria y gráficos sin tarjeta propia, así que puede ir lento.',
    'Something nobody translated': 'Something nobody translated',
  })) assert.equal(say(en), es);
});

test('every gap in a translation has one in the English text', () => {
  for (const [en, es] of Object.entries(ES)) {
    const gaps = en.split('{}').length - 1;
    assert.deepEqual([...new Set([...es.matchAll(/\{(\d)=?\}/g)].map((m) => +m[1]))].sort(), Array.from({ length: gaps }, (_, i) => i), en);
  }
});

test('everything the launcher says is translated', async () => {
  setLanguage('es');
  const missing = [], names = /^(Globe|GL|BE|Player \d)?$/, known = (t) => names.test(t) || t in ES || say(t) !== t;
  const html = (await read('ui/index.html')).replace(/^[\s\S]*<body>/, '');
  for (const [, t] of html.matchAll(/>([^<>]+)</g)) if (!known(t.trim())) missing.push(t.trim());
  for (const [, t] of html.matchAll(/(?:title|aria-label)="([^"]+)"/g)) if (!known(t)) missing.push(t);
  // Errors and messages: whatever reads like a sentence.
  for (const f of ['main.js', 'updater.js', 'account.js', 'safestart.js', 'split.js', 'ui/app.js', 'ui/space/universe.js']) {
    for (const [, a, b] of (await read(f)).replace(/^\s*(\/\/|\/?\*).*$/gm, '').matchAll(/'([A-Z][^'\n]*[a-z]\.)'|"([A-Z][^"\n]*[a-z]\.)"/g)) if (!known(a ?? b)) missing.push(`${f}: ${a ?? b}`);
  }
  for (const [, t] of (await fs.readFile(path.join(src, '../backend/api.go'), 'utf8')).matchAll(/"(?:bad_username|weak_password|bad_login|bad_recovery|signed_out|banned|username_taken|server_error|too_big)", "([^"]+)"/g)) if (!known(t) && !t.includes('image')) missing.push(`backend: ${t}`);
  assert.deepEqual(missing.filter((t) => !/address|Plain http/.test(t)), []); // those are for people who build the launcher
});
