import { test, before, after } from 'node:test';
import assert from 'node:assert/strict';
import WebSocket from 'ws';
import { createChahutServer } from '../src/server.js';

let server;
let url;

before(async () => {
  server = createChahutServer();
  const addr = await server.listen(0, '127.0.0.1');
  url = `ws://127.0.0.1:${addr.port}/ws`;
});

after(async () => {
  await server.close();
});

/** A test client that queues every message it receives. */
function client() {
  const ws = new WebSocket(url);
  const queue = [];
  const waiters = [];
  ws.on('message', (raw) => {
    const msg = JSON.parse(raw.toString());
    const i = waiters.findIndex((w) => w.match(msg));
    if (i >= 0) {
      const [w] = waiters.splice(i, 1);
      w.resolve(msg);
    } else {
      queue.push(msg);
    }
  });
  const opened = new Promise((resolve) => ws.once('open', resolve));
  return {
    ws,
    opened,
    send: (msg) => ws.send(JSON.stringify(msg)),
    next(type, timeout = 2000) {
      const match = (m) => m.t === type;
      const i = queue.findIndex(match);
      if (i >= 0) return Promise.resolve(queue.splice(i, 1)[0]);
      return new Promise((resolve, reject) => {
        const timer = setTimeout(() => reject(new Error(`no ${type} received`)), timeout);
        waiters.push({ match, resolve: (m) => (clearTimeout(timer), resolve(m)) });
      });
    },
    close: () => ws.close(),
  };
}

async function hostRoom(name = 'Inès') {
  const host = client();
  await host.opened;
  host.send({ t: 'host', name, clientId: `host-${Math.random().toString(36).slice(2, 10)}` });
  const hosted = await host.next('hosted');
  return { host, code: hosted.code, token: hosted.token };
}

async function joinRoom(code, name, clientId) {
  const guest = client();
  await guest.opened;
  guest.send({ t: 'join', code, name, clientId: clientId ?? `guest-${Math.random().toString(36).slice(2, 10)}` });
  return guest;
}

test('health endpoint answers', async () => {
  const res = await fetch(url.replace('ws://', 'http://').replace('/ws', '/health'));
  assert.equal(res.status, 200);
  assert.equal((await res.json()).ok, true);
});

test('host gets a four-letter code without ambiguous letters', async () => {
  const { host, code, token } = await hostRoom();
  assert.match(code, /^[A-HJKMNP-Z]{4}$/);
  assert.ok(token.length >= 32);
  host.close();
});

test('guest joins, host is told, messages are relayed both ways', async () => {
  const { host, code } = await hostRoom();
  const guest = await joinRoom(code.toLowerCase(), 'Karim', 'guest-karim-1');
  const joined = await guest.next('joined');
  assert.equal(joined.code, code);
  assert.equal(joined.hostName, 'Inès');

  const notice = await host.next('guest_join');
  assert.equal(notice.name, 'Karim');
  assert.equal(notice.clientId, 'guest-karim-1');

  guest.send({ t: 'to_host', data: { a: 'vote', choice: 'A' } });
  const fromGuest = await host.next('from_guest');
  assert.deepEqual(fromGuest, { t: 'from_guest', clientId: 'guest-karim-1', data: { a: 'vote', choice: 'A' } });

  host.send({ t: 'broadcast', data: { phase: 'play', seq: 1 } });
  const fromHost = await guest.next('from_host');
  assert.deepEqual(fromHost.data, { phase: 'play', seq: 1 });

  host.send({ t: 'to_guest', clientId: 'guest-karim-1', data: { hello: true } });
  assert.deepEqual((await guest.next('from_host')).data, { hello: true });

  guest.close();
  host.close();
});

test('late joiners receive the last broadcast', async () => {
  const { host, code } = await hostRoom();
  host.send({ t: 'broadcast', data: { phase: 'lobby', seq: 7 } });
  await new Promise((r) => setTimeout(r, 50));
  const guest = await joinRoom(code, 'Léa');
  await guest.next('joined');
  assert.deepEqual((await guest.next('from_host')).data, { phase: 'lobby', seq: 7 });
  guest.close();
  host.close();
});

test('unknown code and duplicate names are refused', async () => {
  const { host, code } = await hostRoom('Tom');
  const lost = await joinRoom('ZZZZ', 'Sofia');
  assert.equal((await lost.next('error')).code, 'no_room');

  const twin = await joinRoom(code, 'tom');
  assert.equal((await twin.next('error')).code, 'name_taken');

  const a = await joinRoom(code, 'Adé', 'guest-ade-0001');
  await a.next('joined');
  const b = await joinRoom(code, 'adé', 'guest-ade-0002');
  assert.equal((await b.next('error')).code, 'name_taken');

  for (const c of [lost, twin, a, b, host]) c.close();
});

test('guests cannot act as host', async () => {
  const { host, code } = await hostRoom();
  const guest = await joinRoom(code, 'Karim');
  await guest.next('joined');
  guest.send({ t: 'broadcast', data: { evil: true } });
  assert.equal((await guest.next('error')).code, 'forbidden');
  guest.close();
  host.close();
});

test('a guest who reconnects with the same id keeps their place', async () => {
  const { host, code } = await hostRoom();
  const first = await joinRoom(code, 'Léa', 'guest-lea-0001');
  await first.next('joined');
  await host.next('guest_join');
  first.close();
  assert.equal((await host.next('guest_left')).clientId, 'guest-lea-0001');

  const again = await joinRoom(code, 'Léa', 'guest-lea-0001');
  await again.next('joined');
  const back = await host.next('guest_join');
  assert.equal(back.clientId, 'guest-lea-0001');
  again.close();
  host.close();
});

test('the host can drop and resume with the token', async () => {
  const { host, code, token } = await hostRoom('Inès');
  const guest = await joinRoom(code, 'Karim', 'guest-karim-0009');
  await guest.next('joined');
  await host.next('guest_join');

  host.close();
  await guest.next('host_away');

  const resumed = client();
  await resumed.opened;
  resumed.send({ t: 'host', name: 'Inès', clientId: 'host-again-01', code, token: 'wrong' });
  assert.equal((await resumed.next('error')).code, 'no_room');
  resumed.send({ t: 'host', name: 'Inès', clientId: 'host-again-01', code, token });
  assert.equal((await resumed.next('hosted')).code, code);
  assert.equal((await resumed.next('guest_join')).name, 'Karim');
  await guest.next('host_back');

  resumed.close();
  guest.close();
});

test('kick and close reach the guests', async () => {
  const { host, code } = await hostRoom();
  const kicked = await joinRoom(code, 'Tom', 'guest-tom-00001');
  await kicked.next('joined');
  const stays = await joinRoom(code, 'Sofia', 'guest-sofia-001');
  await stays.next('joined');

  host.send({ t: 'kick', clientId: 'guest-tom-00001' });
  await kicked.next('kicked');

  host.send({ t: 'close' });
  await stays.next('room_closed');
  assert.equal(server.rooms.has(code), false);
  for (const c of [kicked, stays, host]) c.close();
});

test('rooms whose host is gone too long are swept', async () => {
  const { host, code } = await hostRoom();
  host.close();
  await new Promise((r) => setTimeout(r, 50));
  server.sweep(Date.now() + 16 * 60 * 1000);
  assert.equal(server.rooms.has(code), false);
});

test('garbage is answered with an error, not a crash', async () => {
  const c = client();
  await c.opened;
  c.ws.send('not json');
  assert.equal((await c.next('error')).code, 'bad_json');
  c.send({ nope: 1 });
  assert.equal((await c.next('error')).code, 'bad_request');
  c.send({ t: 'ping' });
  await c.next('pong');
  c.close();
});
