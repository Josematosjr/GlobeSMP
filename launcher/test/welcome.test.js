import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';

const dir = path.resolve(import.meta.dirname, '../src/ui/welcome'), film = path.join(dir, 'film.mp4');
test('the welcome film has captions, starts without loading all of it, and is not too big', { skip: !fs.existsSync(film) && 'no film yet' }, () => {
  assert.match(fs.readFileSync(path.join(dir, 'film.vtt'), 'utf8'), /^WEBVTT[\s\S]*-->/);
  const b = fs.readFileSync(film), parts = [];
  for (let i = 0; i + 8 <= b.length;) { parts.push(b.toString('latin1', i + 4, i + 8)); const n = b.readUInt32BE(i); if (n < 8) break; i += n; }
  assert.ok(parts.includes('moov') && parts.indexOf('moov') < parts.indexOf('mdat'), `order: ${parts}`);
  assert.ok(b.length < 40e6, `${b.length} bytes`); // every launcher update carries it
});
