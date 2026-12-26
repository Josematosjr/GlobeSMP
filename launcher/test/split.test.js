import assert from 'node:assert/strict';
import dgram from 'node:dgram';
import { test } from 'node:test';
import { canSplit, freePorts, halfArgs, SINCE, tooSmall } from '../src/split.js';

test('only a game that knows split screen offers it', () => {
  assert.equal(canSplit({ version: SINCE }), true); assert.equal(canSplit({ version: '1.0.0' }), true);
  assert.equal(canSplit({ version: '0.7.9' }), false); assert.equal(canSplit(null), false);
});

test('each half knows its side and how to reach the other', async () => {
  const ports = await freePorts();
  assert.equal(new Set(ports).size, 2);
  for (const p of ports) await new Promise((done, no) => { const s = dgram.createSocket('udp4'); s.once('error', no); s.bind(p, '127.0.0.1', () => s.close(done)); });
  assert.deepEqual(halfArgs(2, [5, 6]), ['--windowed', '--', '--split', '2', '--split-link', '5,6', '--share', '2']);
});

test('says plainly when the computer is small for two games', () => {
  const GB = 2 ** 30, say = (threads, gb, ...vendors) => tooSmall({ threads, memory: gb * GB, gpus: vendors.map(([vendorId, deviceId = 0]) => ({ vendorId, deviceId })) });
  assert.equal(say(16, 31.8, [0x10de]), null); assert.equal(say(8, 11.6, [0x8086, 0x3e92], [0x10de]), null); assert.equal(say(8, 16, [0x8086, 0x56a0]), null);
  assert.match(say(4, 7.8, [0x8086, 0x3e92]), /has a processor with 4 threads, 8 GB of memory and no separate graphics card, so it may run slowly/);
  assert.match(say(16, 16), /has no separate graphics card/); assert.match(say(16, 8, [0x10de]), /has 8 GB of memory, so/);
});
