// Talks to the Globe backend and holds the sign-in. Tokens stay in the main process: the window never sees them.
import fs from 'node:fs/promises';
import { writeAtomic } from './updater.js';

export class ApiError extends Error {
  constructor(status, code, message) { super(message); this.status = status; this.code = code; }
}

/** Plain http is fine on this PC or a home network, never across the internet. */
export function checkBackendUrl(text) {
  let u;
  try { u = new URL(String(text).trim()); } catch { throw new ApiError(0, 'bad_url', 'That is not a full address, like https://play.example.com.'); }
  const h = u.hostname;
  const lan = h === 'localhost' || /^127\.\d+\.\d+\.\d+$/.test(h) || h === '[::1]' || /^10\.\d+\.\d+\.\d+$/.test(h)
    || /^192\.168\.\d+\.\d+$/.test(h) || /^172\.(1[6-9]|2\d|3[01])\.\d+\.\d+$/.test(h);
  if (u.protocol !== 'https:' && !(u.protocol === 'http:' && lan)) {
    throw new ApiError(0, 'insecure_url', 'Use an address that starts with https://. Plain http only works on your own PC or home network.');
  }
  if (u.username || u.password) throw new ApiError(0, 'bad_url', 'Leave names and passwords out of the address.');
  return u.origin;
}

/** Which address to use instead of the built-in one, or null. Only test builds, whose built-in address is
 *  itself on this PC or home network, listen to --globe-address, and only for another such address.
 *  A build made for the public address has no way to be pointed anywhere else. */
export function testAddress(wanted, builtIn, packaged) {
  if (!wanted) return null;
  const local = (u) => { try { return checkBackendUrl(u.replace(/^https:/i, 'http:')); } catch { return null; } };
  if (packaged && !local(builtIn)) return null;
  try { return local(wanted) && checkBackendUrl(wanted); } catch { return null; }
}

export class Account {
  #access = null; #expires = 0; #refresh = null; #refreshing = null;
  /** seal/unseal encrypt with the operating system's key store; seal returns null when there is none. */
  constructor({ file, baseUrl, seal, unseal, onSignedOut = () => {} }) {
    Object.assign(this, { file, baseUrl, seal, unseal, onSignedOut });
    this.username = null;
  }

  get signedIn() { return this.#refresh !== null; }

  async load() {
    try {
      const s = JSON.parse(await fs.readFile(this.file, 'utf8'));
      if (s.origin !== this.baseUrl()) return;
      this.#refresh = this.unseal(Buffer.from(s.sealed, 'base64'));
      this.username = s.username;
    } catch { /* missing or unreadable: the player signs in again */ }
  }

  async request(method, path, { body, token } = {}) {
    let res, out;
    try {
      res = await fetch(this.baseUrl() + path, {
        method, redirect: 'error', signal: AbortSignal.timeout(15000),
        headers: { ...(body && { 'Content-Type': 'application/json' }), ...(token && { Authorization: `Bearer ${token}` }) },
        body: body && JSON.stringify(body),
      });
      out = await res.json();
    } catch {
      throw new ApiError(0, 'offline', "Can't reach Globe right now. Check your internet connection.");
    }
    if (!res.ok) throw new ApiError(res.status, out?.error?.code ?? 'error', out?.error?.message ?? 'Something broke. Try again in a minute.');
    return out;
  }

  async #accept(t) {
    this.#access = t.access_token;
    this.#expires = Date.now() + (t.expires_in - 60) * 1000;
    this.#refresh = t.refresh_token;
    this.username = t.username;
    const sealed = this.seal(t.refresh_token);
    if (sealed) await writeAtomic(this.file, JSON.stringify({ origin: this.baseUrl(), username: t.username, sealed: sealed.toString('base64') }));
    else await fs.rm(this.file, { force: true });
  }

  async #enter(path, body) {
    const t = await this.request('POST', path, { body });
    await this.#accept(t);
    return { username: t.username, recoveryCode: t.recovery_code ?? null };
  }
  signIn(username, password) { return this.#enter('/v1/auth/login', { username, password }); }
  register(username, password) { return this.#enter('/v1/auth/register', { username, password }); }
  recover(username, recovery_code, new_password) { return this.#enter('/v1/auth/recover', { username, recovery_code, new_password }); }

  async forget() {
    this.#access = this.#refresh = this.username = null;
    await fs.rm(this.file, { force: true });
  }

  async signOut(everywhere = false) {
    try { await this.call('POST', everywhere ? '/v1/auth/logout-all' : '/v1/auth/logout', {}); }
    catch (e) { if (everywhere && e.status !== 401) throw e; } // signing out here must work offline too
    await this.forget();
  }

  #token() {
    if (this.#access && Date.now() < this.#expires) return this.#access;
    if (!this.#refresh) throw new ApiError(401, 'signed_out', 'Sign in to continue.');
    // Several calls at once must share one refresh, because each refresh token works once.
    this.#refreshing ??= this.request('POST', '/v1/auth/refresh', { body: { refresh_token: this.#refresh } })
      .then((t) => this.#accept(t).then(() => this.#access))
      .finally(() => { this.#refreshing = null; });
    return this.#refreshing;
  }

  async call(method, path, body) {
    for (let again = false; ; again = true) {
      const used = this.#refresh;
      try { return await this.request(method, path, { body, token: await this.#token() }); }
      catch (e) {
        if (e.status === 401 && !again && this.#access) { this.#access = null; continue; }
        if ((e.status === 401 || e.code === 'banned') && used && (this.#refresh === used || again)) { await this.forget(); this.onSignedOut(e.message); }
        throw e;
      }
    }
  }
}
