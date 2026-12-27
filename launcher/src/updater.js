// Downloads signed releases. Nothing is run or kept unless its hash matches a manifest signed with a key
// built into the launcher. This file uses only Node, so it can be tested without a window.
import { createHash, createPublicKey, verify } from 'node:crypto';
import { createReadStream } from 'node:fs';
import fs from 'node:fs/promises';
import path from 'node:path';

const CONTEXT = Buffer.from('globe-release-v1\n');
const PATH_RE = /^[A-Za-z0-9 _.()+@,'-]+(\/[A-Za-z0-9 _.()+@,'-]+)*$/;
const RESERVED = /^(con|prn|aux|nul|com\d|lpt\d)(\.|$)/i;
const SHA_RE = /^[0-9a-f]{64}$/;
const ED25519_PREFIX = Buffer.from('302a300506032b6570032100', 'hex');

export class UpdateError extends Error {
  constructor(code, message) { super(message); this.code = code; }
}

export function openEnvelope(envelope, publicKeys, { product, platform }) {
  const body = Buffer.from(String(envelope?.payload ?? ''), 'base64');
  const sig = Buffer.from(String(envelope?.signature ?? ''), 'base64');
  const trusted = publicKeys.some((k) => {
    const key = createPublicKey({ key: Buffer.concat([ED25519_PREFIX, Buffer.from(k, 'base64')]), format: 'der', type: 'spki' });
    return verify(null, Buffer.concat([CONTEXT, body]), key, sig);
  });
  const bad = (why) => new UpdateError('bad_release', `This update isn't a genuine Globe release, so it was not installed. (${why})`);
  if (!trusted) throw bad('signature');
  const m = JSON.parse(body.toString('utf8'));
  if (m.product !== product || m.platform !== platform) throw bad('wrong product or system');
  if (!Number.isSafeInteger(m.build) || m.build < 1 || !Array.isArray(m.files) || m.files.length > 20000) throw bad('format');
  const seen = new Set();
  for (const f of m.files) {
    const parts = String(f.path).split('/');
    if (typeof f.path !== 'string' || !PATH_RE.test(f.path) || parts.some((p) => /^\.+$/.test(p) || /[. ]$/.test(p) || RESERVED.test(p))) throw bad('file name');
    if (!Number.isSafeInteger(f.size) || f.size < 0 || !SHA_RE.test(f.sha256)) throw bad('file entry');
    if (seen.has(f.path.toLowerCase())) throw bad('repeated file');
    seen.add(f.path.toLowerCase());
  }
  if (!m.files.some((f) => f.path === m.exe)) throw bad('no program');
  return m;
}

export async function hashFile(file, signal) {
  const h = createHash('sha256');
  for await (const chunk of createReadStream(file, { highWaterMark: 1 << 20, signal })) h.update(chunk);
  return h.digest('hex');
}

async function matches(file, want, signal) {
  try {
    const st = await fs.lstat(file);
    return st.isFile() && st.size === want.size && (await hashFile(file, signal)) === want.sha256;
  } catch (e) {
    if (e.code === 'ENOENT' || e.code === 'ENOTDIR') return false;
    throw e;
  }
}

export async function writeAtomic(file, data, mode = 0o600) {
  await fs.mkdir(path.dirname(file), { recursive: true });
  const tmp = `${file}.tmp`;
  const h = await fs.open(tmp, 'w', mode);
  try { await h.writeFile(data); await h.sync(); } finally { await h.close(); }
  await renameRetry(tmp, file);
}

// Windows virus scanners briefly hold new files open, which makes a rename fail for a moment.
async function renameRetry(from, to) {
  for (let i = 0; ; i++) {
    try { return await fs.rename(from, to); } catch (e) {
      if (i >= 8 || !['EPERM', 'EACCES', 'EBUSY'].includes(e.code)) throw e;
      await new Promise((r) => setTimeout(r, 100 * 2 ** i));
    }
  }
}

const wait = (ms, signal) => new Promise((resolve, reject) => {
  if (signal?.aborted) return reject(signal.reason);
  const stop = () => { clearTimeout(t); reject(signal.reason); };
  const t = setTimeout(() => { signal?.removeEventListener('abort', stop); resolve(); }, ms);
  signal?.addEventListener('abort', stop, { once: true });
});

export class Updater {
  constructor({ dir, baseUrl, publicKeys, product = 'game', platform, idleMs = 30000, retryMs = 1000 }) {
    Object.assign(this, { dir, baseUrl, publicKeys, product, platform, idleMs, retryMs });
  }

  get #currentFile() { return path.join(this.dir, 'current.json'); }
  versionDir(m) { return path.join(this.dir, 'versions', String(m.build)); }
  exePath(m) { return path.join(this.versionDir(m), ...m.exe.split('/')); }

  open(envelope) { return openEnvelope(envelope, this.publicKeys, this); }

  /** The installed manifest, or null. Its signature is checked again every time. */
  async installed() {
    let text;
    try { text = await fs.readFile(this.#currentFile, 'utf8'); } catch (e) { if (e.code === 'ENOENT') return null; throw e; }
    try { return this.open(JSON.parse(text)); } catch { return null; }
  }

  /** The newest release, or null when nothing is published. */
  async latest() {
    const res = await fetch(`${this.baseUrl()}/v1/releases/${this.product}/${this.platform}`, { signal: AbortSignal.timeout(15000), redirect: 'error' });
    if (res.status === 404) return null;
    if (!res.ok) throw new UpdateError('unavailable', "Globe's update service isn't answering. Try again in a minute.");
    const envelope = await res.json();
    const manifest = this.open(envelope);
    const have = await this.installed();
    if (have && manifest.build < have.build) throw new UpdateError('old_release', 'The update service offered an older version than yours, so it was ignored.');
    return { envelope, manifest };
  }

  async verify(m, signal) {
    for (const f of m.files) if (!(await matches(path.join(this.versionDir(m), ...f.path.split('/')), f, signal))) return false;
    return true;
  }

  /** Installs a release next to the current one and switches to it only once every file is right. */
  async install({ envelope, manifest: m }, { onProgress = () => {}, signal } = {}) {
    const old = await this.installed();
    const final = this.versionDir(m), work = `${final}.tmp`;
    // Repairing the installed build: keep the good files, fetch the rest.
    if (await fs.stat(final).catch(() => null)) {
      await fs.rm(work, { recursive: true, force: true });
      await renameRetry(final, work);
    }
    await fs.mkdir(work, { recursive: true });
    await fs.mkdir(path.join(this.dir, 'downloads'), { recursive: true });

    const total = m.files.reduce((n, f) => n + f.size, 0);
    let done = 0;
    const report = (partial = 0) => onProgress({ done: done + partial, total });
    const missing = [];
    const have = new Map();
    for (const f of m.files) {
      signal?.throwIfAborted();
      const target = path.join(work, ...f.path.split('/'));
      if (await matches(target, f, signal)) { have.set(f.sha256, target); done += f.size; report(); } else missing.push(f);
    }
    const need = missing.reduce((n, f) => n + f.size, 0);
    const disk = await fs.statfs(this.dir).catch(() => null);
    if (disk && disk.bavail * disk.bsize < need + 64e6) {
      throw new UpdateError('disk_full', `Free up about ${Math.ceil((need + 64e6) / 1e9 * 10) / 10} GB of disk space, then try again.`);
    }
    const oldBySha = new Map(old ? old.files.map((f) => [f.sha256, path.join(this.versionDir(old), ...f.path.split('/'))]) : []);
    for (const f of missing) {
      signal?.throwIfAborted();
      const target = path.join(work, ...f.path.split('/'));
      await fs.mkdir(path.dirname(target), { recursive: true });
      await fs.rm(target, { recursive: true, force: true });
      const local = have.get(f.sha256) ?? oldBySha.get(f.sha256);
      if (local && (await matches(local, f, signal))) {
        await fs.copyFile(local, target);
        if (!(await matches(target, f, signal))) throw new UpdateError('disk', "A file didn't copy correctly. Check your disk, then try again.");
      } else {
        await renameRetry(await this.#download(f, report, signal), target);
      }
      have.set(f.sha256, target);
      done += f.size;
      report();
    }
    if (process.platform !== 'win32') for (const f of m.files) await fs.chmod(path.join(work, ...f.path.split('/')), f.exec ? 0o755 : 0o644);
    signal?.throwIfAborted();
    await renameRetry(work, final);
    await writeAtomic(this.#currentFile, JSON.stringify(envelope));
    await this.#prune(m, old);
    return m;
  }

  async #prune(m, old) {
    const keep = new Set([String(m.build), old && String(old.build)]);
    const vdir = path.join(this.dir, 'versions');
    for (const name of await fs.readdir(vdir)) if (!keep.has(name)) await fs.rm(path.join(vdir, name), { recursive: true, force: true }).catch(() => {});
    await fs.rm(path.join(this.dir, 'downloads'), { recursive: true, force: true }).catch(() => {});
  }

  async #download(f, report, signal) {
    const part = path.join(this.dir, 'downloads', `${f.sha256}.part`);
    let failures = 0, corrupt = 0;
    for (;;) {
      const before = (await fs.stat(part).catch(() => null))?.size ?? 0;
      try {
        await this.#fetchPart(f, part, report, signal);
      } catch (e) {
        signal?.throwIfAborted();
        if (e instanceof UpdateError) throw e;
        if (['ENOSPC', 'EACCES', 'EPERM', 'EROFS'].includes(e.code)) throw new UpdateError('disk', `Globe can't write to its folder (${e.code}). Check your disk space, then try again.`);
        const now = (await fs.stat(part).catch(() => null))?.size ?? 0;
        failures = now > before ? 1 : failures + 1;
        if (failures >= 5) throw new UpdateError('network', 'The download stopped. Check your internet connection; it will continue where it left off.');
        await wait(this.retryMs * 2 ** (failures - 1), signal);
        continue;
      }
      if (await matches(part, f, signal)) return part;
      await fs.rm(part, { force: true });
      if (++corrupt >= 3) throw new UpdateError('corrupt', "A downloaded file doesn't match the official release, so it was thrown away. Try again later.");
    }
  }

  async #fetchPart(f, part, report, signal) {
    let have = (await fs.stat(part).catch(() => null))?.size ?? 0;
    if (have > f.size) { await fs.rm(part); have = 0; }
    if (have === f.size) { if (!have) await fs.writeFile(part, ''); return; }
    const idle = new AbortController();
    let timer;
    const alive = () => { clearTimeout(timer); timer = setTimeout(() => idle.abort(new Error('stalled')), this.idleMs); };
    alive();
    const both = signal ? AbortSignal.any([signal, idle.signal]) : idle.signal;
    let file, quit;
    try {
      const res = await fetch(`${this.baseUrl()}/v1/files/${f.sha256}`, {
        headers: have ? { Range: `bytes=${have}-` } : {}, redirect: 'error',
        signal: both,
      });
      if (res.status !== 200 && res.status !== 206) {
        await res.body?.cancel();
        throw new Error(`status ${res.status}`);
      }
      if (res.status === 200 || !res.headers.get('content-range')?.startsWith(`bytes ${have}-`)) {
        if (res.status === 206) throw new Error('unexpected range');
        have = 0;
      }
      file = await fs.open(part, have ? 'a' : 'w');
      // fetch forgets its signal once Node tidies up memory, and a stalled download would then wait forever.
      const reader = res.body.getReader();
      quit = () => { reader.cancel().catch(() => {}); };
      both.addEventListener('abort', quit, { once: true });
      for (;;) {
        both.throwIfAborted();
        const { done, value: chunk } = await reader.read();
        if (done) break;
        alive();
        have += chunk.length;
        if (have > f.size) throw new UpdateError('corrupt', "A downloaded file doesn't match the official release, so it was thrown away. Try again later.");
        await file.write(chunk);
        report(have);
      }
      both.throwIfAborted();
      await file.sync();
      if (have < f.size) throw new Error('cut off');
    } catch (e) {
      if (e.code === 'corrupt') await fs.rm(part, { force: true }).catch(() => {});
      throw e;
    } finally {
      clearTimeout(timer);
      if (quit) { both.removeEventListener('abort', quit); quit(); }
      await file?.close();
    }
  }
}

/** True when version a is newer than b, comparing 1.2.10 style numbers. */
export function newer(a, b) {
  const p = (v) => String(v).split(/[.+-]/).slice(0, 3).map((n) => parseInt(n, 10) || 0);
  const x = p(a), y = p(b);
  for (let i = 0; i < 3; i++) if ((x[i] ?? 0) !== (y[i] ?? 0)) return (x[i] ?? 0) > (y[i] ?? 0);
  return false;
}
