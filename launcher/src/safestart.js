import fs from 'node:fs/promises';
import path from 'node:path';

const SOON = 15000;
const CRASHES = ['SIGSEGV', 'SIGABRT', 'SIGBUS', 'SIGILL', 'SIGFPE', 'SIGTRAP', 'SIGSYS'];
/** Godot's older graphics mode (OpenGL). */
export const SIMPLE = ['--rendering-method', 'gl_compatibility'];

/**
 * Whether this build starts in the older graphics mode. `note`: what its last start taught, `arm`: Windows on an ARM processor.
 * Those laptops start in it from the beginning: with the normal one a Snapdragon X Plus stood still in the opening film.
 */
export const startsSimple = (note, build, arm) => (note?.build === build ? note.simple !== false : arm);

/** The note the game writes as soon as its own code runs. From then on it looks after bad starts itself. In split screen each half has its own. */
export function noteFile(platform, env, home, half = 0) {
  const root = platform === 'windows' ? path.join(env.APPDATA || path.join(home, 'AppData/Roaming'), 'Godot') : path.join(env.XDG_DATA_HOME || path.join(home, '.local/share'), 'godot');
  return path.join(root, 'app_userdata/Globe', half ? `split_${half}` : '', 'start.cfg');
}
export const noted = async (file, since) => ((await fs.stat(file).catch(() => null))?.mtimeMs ?? 0) >= since;

/**
 * What to make of the game's end. `ran`: its own code got to run, `simple`: it was started in the older graphics mode.
 * Returns the words for the player, and whether the next start should be `simple`.
 */
export function afterwards({ code, signal, ms, ran, simple }) {
  if (!code && !CRASHES.includes(signal)) return { message: null, simple };
  if (ms >= SOON) return { message: 'Globe closed unexpectedly.', simple };
  if (ran) return { message: 'Globe closed while starting. Press Play to try again.', simple };
  if (simple) return { message: 'Globe closed while starting. Try repairing the files in Settings.', simple: false }; // it didn't help
  return { message: 'Globe closed while starting. Press Play to try again with simpler graphics.', simple: true };
}
