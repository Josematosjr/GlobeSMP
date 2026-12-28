import assert from 'node:assert/strict';
import path from 'node:path';
import { test } from 'node:test';
import { afterwards, noteFile, startsSimple } from '../src/safestart.js';

test('a crash before the game runs leads to simpler graphics, and back when that does not help', () => {
  const end = (o) => afterwards({ code: 0, signal: null, ms: 2000, ran: false, simple: false, ...o });
  assert.deepEqual(end({}), { message: null, simple: false });
  assert.deepEqual(end({ code: null, signal: 'SIGTERM' }), { message: null, simple: false }); // somebody closed it
  for (const crash of [{ code: 0xc0000005 }, { code: null, signal: 'SIGSEGV' }, { code: null, signal: 'SIGABRT' }]) {
    assert.equal(end(crash).simple, true);
    assert.equal(end({ ...crash, ran: true }).simple, false); // the game looks after it itself
    assert.equal(end({ ...crash, ms: 60000 }).simple, false);
    assert.equal(end({ ...crash, simple: true }).simple, false);
    assert.equal(end({ ...crash, simple: true, ms: 60000 }).simple, true); // it did start
    assert.ok(end(crash).message);
  }
  assert.equal(end({ simple: true }).simple, true);
});

test('Windows on ARM starts in simpler graphics, unless that failed with this build', () => {
  assert.equal(startsSimple(null, 5, true), true);
  assert.equal(startsSimple(null, 5, false), false);
  assert.equal(startsSimple({ build: 5 }, 5, false), true); // a note from an older launcher
  assert.equal(startsSimple({ build: 4, simple: true }, 5, false), false); // an update gets a normal start
  assert.equal(startsSimple({ build: 5, simple: false }, 5, true), false);
  assert.equal(startsSimple({ build: 4, simple: false }, 5, true), true);
});

test("finds the game's note", () => {
  const p = (s) => s.split(path.sep).join('/');
  assert.equal(p(noteFile('linux', {}, '/home/a')), '/home/a/.local/share/godot/app_userdata/Globe/start.cfg');
  assert.equal(p(noteFile('linux', { XDG_DATA_HOME: '/d' }, '/home/a')), '/d/godot/app_userdata/Globe/start.cfg');
  assert.equal(p(noteFile('linux', {}, '/home/a', 2)), '/home/a/.local/share/godot/app_userdata/Globe/split_2/start.cfg');
  assert.equal(p(noteFile('windows', { APPDATA: '/r' }, '/h')), '/r/Godot/app_userdata/Globe/start.cfg');
});
