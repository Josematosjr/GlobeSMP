import assert from 'node:assert/strict';
import { execFile, spawn } from 'node:child_process';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { after, test } from 'node:test';
import { Account, testAddress } from '../src/account.js';

const be = process.env.BACKEND, url = 'http://127.0.0.1:8798';
test('session survives restarts, parallel calls and lost connections', { skip: !be }, async () => {
  const dir = await fs.mkdtemp(path.join(os.tmpdir(), 'globe-a-'));
  const srv = spawn(be, ['--data', dir, 'serve', '--addr', '127.0.0.1:8798'], { stdio: 'ignore' });
  after(() => { srv.kill(); });
  for (let i = 0; i < 50; i++) { try { await fetch(`${url}/v1/health`); break; } catch { await new Promise((r) => setTimeout(r, 100)); } }
  let base = url, out = null;
  const file = path.join(dir, 'session.json');
  const mk = () => new Account({ file, baseUrl: () => base, seal: (t) => Buffer.from(t).reverse(), unseal: (b) => Buffer.from(b).reverse().toString(), onSignedOut: (m) => { out = m; } });
  await mk().register('Ana', 'voxel planet 9');
  assert.doesNotMatch(await fs.readFile(file, 'utf8'), /gr_|ga_/);
  let a = mk(); await a.load();
  assert.equal(a.username, 'Ana');
  const all = await Promise.all(Array.from({ length: 8 }, () => a.call('GET', '/v1/me'))); // one shared refresh
  assert.ok(all.every((m) => m.username === 'Ana'));
  a = mk(); await a.load(); base = 'http://127.0.0.1:1';
  await assert.rejects(a.call('GET', '/v1/me'), { code: 'offline' });
  assert.ok(a.signedIn && out === null); // offline is not signed out
  base = url; await a.call('GET', '/v1/me');
  const b = mk(); await b.signIn('Ana', 'voxel planet 9'); await b.signOut(true);
  await assert.rejects(a.call('GET', '/v1/me'));
  assert.ok(!a.signedIn && out);
  await assert.rejects(fs.stat(file));
});

test('only builds for testing can be pointed at another address, and only nearby', () => {
  const local = 'http://127.0.0.1:8787', real = 'https://play.globe.example';
  assert.equal(testAddress('http://127.0.0.1:9000', local, true), 'http://127.0.0.1:9000');
  assert.equal(testAddress('http://192.168.1.20:8787', local, true), 'http://192.168.1.20:8787');
  assert.equal(testAddress('https://evil.example', local, true), null);
  assert.equal(testAddress('http://127.0.0.1:9000', real, true), null);
  assert.equal(testAddress('http://127.0.0.1:9000', real, false), 'http://127.0.0.1:9000'); // running from source
  assert.equal(testAddress('nonsense', local, true), null);
  assert.equal(testAddress(undefined, local, true), null);
});
