// Split screen: Globe runs twice, side by side, each half with its own account. The halves arrange themselves (game: client/split.gd).
import dgram from 'node:dgram';
import { newer } from './updater.js';

/** The first version of the game that knows split screen. */
export const SINCE = '0.8.0';
export const canSplit = (m) => !!m && !newer(SINCE, m.version);

/** What half `n` (1 left, 2 right) is started with. Passes never go here: other programs can read these. */
export const halfArgs = (n, ports) => ['--windowed', '--', '--split', String(n), '--split-link', ports.join(','), '--share', '2'];

/** Two free ports for the halves to talk to each other, on this computer only. */
export async function freePorts() {
  const socks = [dgram.createSocket('udp4'), dgram.createSocket('udp4')];
  try {
    return await Promise.all(socks.map((s) => new Promise((done, no) => { s.once('error', no); s.bind(0, '127.0.0.1', () => done(s.address().port)); })));
  } finally { for (const s of socks) s.close(); }
}

const NVIDIA = 0x10de, AMD = 0x1002, INTEL = 0x8086;
/** Whether one of these is a graphics card and not part of the processor. AMD uses one maker number for both, so it gets the benefit of the doubt. */
const card = ({ vendorId, deviceId }) => vendorId === NVIDIA || vendorId === AMD || (vendorId === INTEL && [0x56, 0xe2].includes(deviceId >> 8));

/** Two games need about twice the computer. Says what is short, or null. It never stops anybody. */
export function tooSmall({ threads, memory, gpus }) {
  const gb = Math.round(memory / 2 ** 30), short = [];
  if (threads < 8) short.push(`a processor with ${threads} threads`);
  if (gb < 11) short.push(`${gb} GB of memory`); // a computer with 12 reports a little less
  if (!gpus.some(card)) short.push('no separate graphics card');
  if (!short.length) return null;
  const list = short.length > 1 ? `${short.slice(0, -1).join(', ')} and ${short.at(-1)}` : short[0];
  return `Split screen runs Globe twice. This computer has ${list}, so it may run slowly.`;
}
