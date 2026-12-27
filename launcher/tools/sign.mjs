// Signs Windows programs so that Windows knows who made them: node launcher/tools/sign.mjs <files>
// electron-builder calls it too, for every .exe and .dll that goes into the launcher (package.json, build.win).
//   SIGN_ACCOUNT, SIGN_PROFILE, SIGN_ENDPOINT, SIGN_TOKEN: Microsoft Artifact Signing, see release/README.md
//   SIGN_PRACTICE=1: a throwaway certificate that no computer trusts, to try everything out
// With neither it leaves the files as they are. JSIGN_JAR can name a jsign that is already there.
import { execFile } from 'node:child_process';
import { createHash } from 'node:crypto';
import fs from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { promisify } from 'node:util';

const VERSION = '7.7', SUM = '61045bff112a523422fc0a8aa90b45c3606666608ad07b180809adc25dea4db1';
const run = promisify(execFile), env = process.env, dir = path.join(os.tmpdir(), 'globe-sign');
let tool, practice;

async function jsign() {
  const jar = env.JSIGN_JAR || path.join(dir, `jsign-${VERSION}.jar`);
  const good = async () => createHash('sha256').update(await fs.readFile(jar)).digest('hex') === SUM;
  if (await good().catch(() => false)) return jar;
  await fs.mkdir(dir, { recursive: true });
  await run('curl', ['-fsSL', '--retry', '5', '-o', jar, `https://github.com/ebourg/jsign/releases/download/${VERSION}/jsign-${VERSION}.jar`]);
  if (!(await good())) throw new Error('jsign is not the file it should be');
  return jar;
}

async function practiceKey() {
  await fs.mkdir(dir, { recursive: true });
  const file = path.join(await fs.mkdtemp(path.join(dir, 'key-')), 'practice.p12');
  await run('keytool', ['-genkeypair', '-keystore', file, '-storetype', 'PKCS12', '-storepass', 'practice', '-alias', 'practice', '-keyalg', 'RSA', '-keysize', '3072',
    '-validity', '7', '-dname', 'CN=Globe practice (not trusted)', '-ext', 'ExtendedKeyUsage=codeSigning']);
  return file;
}

/** Whether a Windows program carries a signature: the fifth data directory of its header says where it is. */
export async function signed(file) {
  const f = await fs.open(file);
  try {
    const read = async (at, n) => (await f.read(Buffer.alloc(n), 0, n, at)).buffer;
    const pe = (await read(0x3c, 4)).readUInt32LE(0), head = await read(pe, 24 + 112 + 40);
    if (head.toString('latin1', 0, 4) !== 'PE\0\0') throw new Error(`${file} is not a Windows program`);
    return head.readUInt32LE(24 + (head.readUInt16LE(24) === 0x20b ? 112 : 96) + 4 * 8 + 4) > 0;
  } finally { await f.close(); }
}

export async function signFile(file) {
  const real = Boolean(env.SIGN_ACCOUNT);
  if (!real && !env.SIGN_PRACTICE) return false;
  if (file.endsWith('.dll') && (await signed(file))) return false; // Microsoft's own keep their signature
  let how;
  if (real) {
    for (const k of ['SIGN_PROFILE', 'SIGN_ENDPOINT', 'SIGN_TOKEN']) if (!env[k]) throw new Error(`${k} is missing`);
    // jsign adds a timestamp by itself here. Without one the signature would end with the certificate, after three days.
    how = ['--storetype', 'TRUSTEDSIGNING', '--keystore', env.SIGN_ENDPOINT, '--storepass', 'env:SIGN_TOKEN', '--alias', `${env.SIGN_ACCOUNT}/${env.SIGN_PROFILE}`];
  } else how = ['--storetype', 'PKCS12', '--keystore', await (practice ??= practiceKey()), '--storepass', 'practice', '--alias', 'practice'];
  const { stdout } = await run('java', ['-jar', await (tool ??= jsign()), ...how, '--alg', 'SHA-256', '--replace', '--name', 'Globe', file]);
  if (!(await signed(file))) throw new Error(`${file} has no signature: ${stdout}`);
  console.log(`signed${real ? '' : ' for practice'}: ${path.basename(file)}`);
  return true;
}

export default (job) => signFile(job.path); // for electron-builder

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) for (const f of process.argv.slice(2)) await signFile(f);
