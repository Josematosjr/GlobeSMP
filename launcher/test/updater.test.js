import assert from 'node:assert/strict';
import { createHash, generateKeyPairSync, sign } from 'node:crypto';
import fs from 'node:fs/promises';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { after, beforeEach, test } from 'node:test';
import { setFlagsFromString } from 'node:v8';
import { runInNewContext } from 'node:vm';
import { Updater, newer } from '../src/updater.js';
import { checkBackendUrl } from '../src/account.js';

const { publicKey, privateKey } = generateKeyPairSync('ed25519');
const pub = publicKey.export({ format: 'der', type: 'spki' }).subarray(-32).toString('base64');
const sha = (b) => createHash('sha256').update(b).digest('hex');
let release, files, hook, requests, dir, up;

function make(build, contents, extra = {}, key = privateKey) {
  const m = { product: 'game', platform: 'linux', version: `0.0.${build}`, build, exe: 'Globe', notes: '', files: Object.entries(contents)
    .map(([p, b]) => ({ path: p, size: b.length, sha256: sha(b), exec: p === 'Globe' })), ...extra };
  for (const b of Object.values(contents)) files.set(sha(b), Buffer.from(b));
  const body = Buffer.from(JSON.stringify(m));
  return { payload: body.toString('base64'), signature: sign(null, Buffer.concat([Buffer.from('globe-release-v1\n'), body]), key).toString('base64') };
}
const server = http.createServer((req, res) => {
  requests.push([req.url, req.headers.range]);
  if (req.url.startsWith('/v1/releases/')) return res.end(JSON.stringify(release));
  const id = req.url.split('/').pop();
  if (hook?.(req, res, id)) return;
  const b = files.get(id), from = Number(req.headers.range?.match(/=(\d+)-/)?.[1] ?? 0);
  res.writeHead(from ? 206 : 200, from ? { 'Content-Range': `bytes ${from}-${b.length - 1}/${b.length}` } : {});
  res.end(b.subarray(from));
});
await new Promise((r) => server.listen(0, '127.0.0.1', r));
after(() => server.close());
const pack = Buffer.alloc(3_000_000, 'globe!');

beforeEach(async () => {
  files = new Map(); hook = null; requests = [];
  dir = await fs.mkdtemp(path.join(os.tmpdir(), 'globe-'));
  up = new Updater({ dir, baseUrl: () => `http://127.0.0.1:${server.address().port}`, publicKeys: [pub], platform: 'linux', idleMs: 300, retryMs: 1 });
});
const run = async (o) => up.install(await up.latest(), o);
const readGame = async (p) => fs.readFile(path.join(up.versionDir(await up.installed()), p));
const fetched = () => requests.filter(([u]) => u.startsWith('/v1/files/')).length;

test('installs, then downloads only what changed', async () => {
  release = make(1, { Globe: 'one', 'lib/a.pck': pack });
  await run();
  if (process.platform !== 'win32') assert.equal((await fs.stat(up.exePath(await up.installed()))).mode & 0o777, 0o755);
  requests = [];
  release = make(2, { Globe: 'two', 'lib/a.pck': pack, 'copy.pck': pack });
  await run();
  assert.equal(fetched(), 1);
  assert.equal(String(await readGame('Globe')), 'two');
  assert.deepEqual(await readGame('copy.pck'), pack);
  release = make(3, { Globe: 'three' });
  await run();
  assert.deepEqual((await fs.readdir(path.join(dir, 'versions'))).sort(), ['2', '3']);
});

test('continues a cut-off download, also after a restart', async () => {
  release = make(1, { Globe: 'one', 'a.pck': pack });
  const stop = new AbortController();
  hook = (_q, res, id) => { if (id !== sha(pack)) return false; res.writeHead(200); res.write(pack.subarray(0, 1_000_000)); return true; };
  await assert.rejects(run({ signal: stop.signal, onProgress: (p) => { if (p.done >= 1_000_000) stop.abort(); } }));
  assert.equal(await up.installed(), null);
  hook = null; requests = [];
  await run();
  const again = requests.filter(([u]) => u.startsWith('/v1/files/'));
  assert.equal(again.length, 1);
  assert.match(again[0][1], /^bytes=[1-9]\d+-$/);
  assert.deepEqual(await readGame('a.pck'), pack);
});

test('survives dropped connections and stalls', async () => {
  release = make(1, { Globe: 'one', 'a.pck': pack });
  let n = 0;
  hook = (req, res, id) => {
    if (id !== sha(pack) || n++ > 6) return false;
    const from = Number(req.headers.range?.match(/=(\d+)-/)?.[1] ?? 0);
    res.writeHead(from ? 206 : 200, from ? { 'Content-Range': `bytes ${from}-${pack.length - 1}/${pack.length}` } : {});
    res.write(pack.subarray(from, from + 200_000), () => { if (n !== 3) setTimeout(() => res.destroy(), 20); });
    return true;
  };
  await run();
  assert.deepEqual(await readGame('a.pck'), pack);
});

test('notices a stall after memory was tidied up', { timeout: 10000 }, async () => {
  setFlagsFromString('--expose-gc');
  const gc = runInNewContext('gc');
  release = make(1, { Globe: 'one', 'a.pck': pack });
  let n = 0;
  hook = (_q, res, id) => {
    if (id !== sha(pack) || n++) return false;
    res.writeHead(200); res.write(pack.subarray(0, 200_000));
    for (let t = 20; t < 280; t += 40) setTimeout(gc, t);
    return true;
  };
  await run();
  assert.deepEqual(await readGame('a.pck'), pack);
});

test('throws away tampered files and keeps the working version', async () => {
  release = make(1, { Globe: 'one' });
  await run();
  release = make(2, { Globe: 'two!' });
  hook = (_q, res) => { res.end('evil'); return true; };
  await assert.rejects(run(), { code: 'corrupt' });
  hook = (_q, res) => { res.end('much too long'); return true; };
  await assert.rejects(run(), { code: 'corrupt' });
  assert.equal((await up.installed()).build, 1);
  assert.equal(String(await readGame('Globe')), 'one');
});

test('refuses releases that are not genuine', async () => {
  const other = generateKeyPairSync('ed25519').privateKey;
  const cases = [
    make(1, { Globe: 'x' }, {}, other), { payload: '', signature: '' }, {},
    make(1, { Globe: 'x' }, { product: 'launcher' }), make(1, { Globe: 'x' }, { platform: 'windows' }), make(1, { Globe: 'x' }, { exe: 'nope' }),
    ...['../x', 'a/../../x', '/etc/x', 'C:/x', 'a\\b', '..', 'nul.txt', 'a./b', 'x:y', 'globe'].map((p) => make(1, { Globe: 'x', [p]: 'y' })),
  ];
  const edited = make(1, { Globe: 'x' });
  edited.payload = Buffer.from(Buffer.from(edited.payload, 'base64').toString().replace('0.0.1', '0.0.9')).toString('base64');
  for (release of [...cases, edited]) await assert.rejects(up.latest(), { code: 'bad_release' });
});

test('refuses to go back to an older build', async () => {
  const old = make(1, { Globe: 'one' });
  release = make(2, { Globe: 'two' });
  await run();
  release = old;
  await assert.rejects(up.latest(), { code: 'old_release' });
});

test('finds and repairs damaged files', async () => {
  release = make(1, { Globe: 'one', 'a.pck': pack });
  const m = await run();
  assert.equal(await up.verify(m), true);
  await fs.writeFile(up.exePath(m), 'bad');
  assert.equal(await up.verify(m), false);
  requests = [];
  await run();
  assert.equal(fetched(), 1);
  assert.equal(await up.verify(m), true);
});

test('compares versions and checks addresses', () => {
  assert.ok(newer('0.10.0', '0.9.9') && !newer('0.1.0', '0.1.0') && !newer('0.1.0', '0.2.0'));
  assert.equal(checkBackendUrl('https://play.example.com/x'), 'https://play.example.com');
  assert.equal(checkBackendUrl(' http://192.168.1.5:8787 '), 'http://192.168.1.5:8787');
  for (const u of ['http://example.com', 'http://10.evil.com', 'file:///x', 'nope', 'https://a:b@c.com']) assert.throws(() => checkBackendUrl(u));
});
