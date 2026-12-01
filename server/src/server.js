// Chahut realtime server.
//
// The host's phone runs the game; this server only keeps rooms and relays
// messages between the host and the guests. Every message is a JSON object
// with a `t` (type) field.
//
// Client -> server
//   {t:'host', name, clientId, code?, token?}  create a room, or resume it (code + token)
//   {t:'join', code, name, clientId}           join (or rejoin) a room as a guest
//   {t:'to_host', data}                         guest -> host
//   {t:'broadcast', data}                       host -> every guest (also kept for late joiners)
//   {t:'to_guest', clientId, data}              host -> one guest
//   {t:'kick', clientId}                        host removes a guest
//   {t:'close'}                                 host ends the room
//   {t:'ping'}
//
// Server -> client
//   {t:'hosted', code, token}                  to the host
//   {t:'joined', code, clientId, hostName}     to a guest
//   {t:'guest_join', clientId, name}           to the host (also on reconnection)
//   {t:'guest_left', clientId}                 to the host
//   {t:'from_guest', clientId, data}           to the host
//   {t:'from_host', data}                      to guests
//   {t:'host_away'} / {t:'host_back'}          to guests
//   {t:'kicked'} / {t:'room_closed'}           to guests
//   {t:'error', code, message}
//   {t:'pong'}

import http from 'node:http';
import crypto from 'node:crypto';
import { WebSocketServer } from 'ws';

const CODE_LETTERS = 'ABCDEFGHJKMNPQRSTUVWXYZ';

export const LIMITS = {
  maxPayload: 32 * 1024,
  maxGuests: 24,
  maxRooms: 1000,
  nameLength: 18,
  hostAwayMs: 15 * 60 * 1000,
  idleMs: 6 * 60 * 60 * 1000,
  messagesPerSecond: 30,
};

function cleanName(raw) {
  if (typeof raw !== 'string') return '';
  return raw.replace(/\s+/g, ' ').trim().slice(0, LIMITS.nameLength);
}

function cleanId(raw) {
  return typeof raw === 'string' && /^[A-Za-z0-9_-]{6,64}$/.test(raw) ? raw : null;
}

function send(ws, msg) {
  if (ws && ws.readyState === 1) ws.send(JSON.stringify(msg));
}

export function createChahutServer({ log = () => {} } = {}) {
  /** @type {Map<string, any>} */
  const rooms = new Map();

  function newCode() {
    for (let attempt = 0; attempt < 50; attempt++) {
      let code = '';
      for (let i = 0; i < 4; i++) code += CODE_LETTERS[crypto.randomInt(CODE_LETTERS.length)];
      if (!rooms.has(code)) return code;
    }
    return null;
  }

  function touch(room) {
    room.lastActivity = Date.now();
  }

  function closeRoom(room, reason) {
    for (const guest of room.guests.values()) {
      send(guest.ws, { t: 'room_closed', reason });
      if (guest.ws) guest.ws.room = null;
    }
    if (room.host.ws) room.host.ws.room = null;
    rooms.delete(room.code);
    log(`room ${room.code} closed (${reason})`);
  }

  function sweep(now = Date.now()) {
    for (const room of rooms.values()) {
      const hostGoneTooLong = !room.host.ws && now - room.host.leftAt > LIMITS.hostAwayMs;
      const idle = now - room.lastActivity > LIMITS.idleMs;
      if (hostGoneTooLong || idle) closeRoom(room, hostGoneTooLong ? 'host_gone' : 'idle');
    }
  }

  function handleHost(ws, msg) {
    const clientId = cleanId(msg.clientId);
    const name = cleanName(msg.name);
    if (!clientId || !name) return send(ws, { t: 'error', code: 'bad_request', message: 'Nom ou identifiant invalide.' });

    if (msg.code && msg.token) {
      const room = rooms.get(String(msg.code).toUpperCase());
      if (!room || room.token !== msg.token) {
        return send(ws, { t: 'error', code: 'no_room', message: 'Cette partie n’existe plus.' });
      }
      if (room.host.ws && room.host.ws !== ws) room.host.ws.close(4000, 'replaced');
      room.host.ws = ws;
      room.host.leftAt = 0;
      ws.room = room;
      ws.role = 'host';
      touch(room);
      send(ws, { t: 'hosted', code: room.code, token: room.token });
      for (const [id, guest] of room.guests) {
        if (guest.ws) send(ws, { t: 'guest_join', clientId: id, name: guest.name });
      }
      for (const guest of room.guests.values()) send(guest.ws, { t: 'host_back' });
      return;
    }

    if (rooms.size >= LIMITS.maxRooms) sweep();
    if (rooms.size >= LIMITS.maxRooms) return send(ws, { t: 'error', code: 'full', message: 'Le serveur est plein, réessaie plus tard.' });
    const code = newCode();
    if (!code) return send(ws, { t: 'error', code: 'full', message: 'Impossible de créer une partie.' });
    const room = {
      code,
      token: crypto.randomBytes(16).toString('hex'),
      host: { ws, clientId, name, leftAt: 0 },
      guests: new Map(),
      lastBroadcast: null,
      lastActivity: Date.now(),
    };
    rooms.set(code, room);
    ws.room = room;
    ws.role = 'host';
    send(ws, { t: 'hosted', code, token: room.token });
    log(`room ${code} created by ${name}`);
  }

  function handleJoin(ws, msg) {
    const clientId = cleanId(msg.clientId);
    const name = cleanName(msg.name);
    const room = rooms.get(String(msg.code || '').toUpperCase());
    if (!clientId || !name) return send(ws, { t: 'error', code: 'bad_request', message: 'Nom ou identifiant invalide.' });
    if (!room) return send(ws, { t: 'error', code: 'no_room', message: 'Aucune partie avec ce code.' });

    const existing = room.guests.get(clientId);
    const lower = name.toLowerCase();
    const nameTaken =
      room.host.name.toLowerCase() === lower ||
      [...room.guests.entries()].some(([id, g]) => id !== clientId && g.name.toLowerCase() === lower);
    if (nameTaken) return send(ws, { t: 'error', code: 'name_taken', message: `« ${name} » est déjà pris dans cette partie.` });
    if (!existing && room.guests.size >= LIMITS.maxGuests) {
      return send(ws, { t: 'error', code: 'room_full', message: 'Cette partie est complète.' });
    }

    if (existing && existing.ws && existing.ws !== ws) existing.ws.close(4000, 'replaced');
    room.guests.set(clientId, { ws, name });
    ws.room = room;
    ws.role = 'guest';
    ws.clientId = clientId;
    touch(room);
    send(ws, { t: 'joined', code: room.code, clientId, hostName: room.host.name });
    if (!room.host.ws) send(ws, { t: 'host_away' });
    if (room.lastBroadcast !== null) send(ws, { t: 'from_host', data: room.lastBroadcast });
    send(room.host.ws, { t: 'guest_join', clientId, name });
  }

  function handleMessage(ws, msg) {
    if (msg.t === 'ping') return send(ws, { t: 'pong' });
    if (msg.t === 'host') return handleHost(ws, msg);
    if (msg.t === 'join') return handleJoin(ws, msg);

    const room = ws.room;
    if (!room || !rooms.has(room.code)) return send(ws, { t: 'error', code: 'no_room', message: 'Tu n’es dans aucune partie.' });
    touch(room);

    if (ws.role === 'guest') {
      if (msg.t === 'to_host') return send(room.host.ws, { t: 'from_guest', clientId: ws.clientId, data: msg.data ?? null });
      if (msg.t === 'leave') {
        room.guests.delete(ws.clientId);
        ws.room = null;
        return send(room.host.ws, { t: 'guest_left', clientId: ws.clientId, gone: true });
      }
      return send(ws, { t: 'error', code: 'forbidden', message: 'Action réservée à l’hôte.' });
    }

    switch (msg.t) {
      case 'broadcast':
        room.lastBroadcast = msg.data ?? null;
        for (const guest of room.guests.values()) send(guest.ws, { t: 'from_host', data: room.lastBroadcast });
        return;
      case 'to_guest': {
        const guest = room.guests.get(msg.clientId);
        if (guest) send(guest.ws, { t: 'from_host', data: msg.data ?? null });
        return;
      }
      case 'kick': {
        const guest = room.guests.get(msg.clientId);
        if (guest) {
          send(guest.ws, { t: 'kicked' });
          if (guest.ws) guest.ws.room = null;
          room.guests.delete(msg.clientId);
        }
        return;
      }
      case 'close':
        return closeRoom(room, 'host_closed');
      default:
        return send(ws, { t: 'error', code: 'unknown', message: `Message inconnu : ${msg.t}` });
    }
  }

  function handleClose(ws) {
    const room = ws.room;
    if (!room || !rooms.has(room.code)) return;
    if (ws.role === 'host' && room.host.ws === ws) {
      room.host.ws = null;
      room.host.leftAt = Date.now();
      for (const guest of room.guests.values()) send(guest.ws, { t: 'host_away' });
    } else if (ws.role === 'guest') {
      const guest = room.guests.get(ws.clientId);
      if (guest && guest.ws === ws) {
        guest.ws = null;
        send(room.host.ws, { t: 'guest_left', clientId: ws.clientId });
      }
    }
  }

  const httpServer = http.createServer((req, res) => {
    if (req.url === '/health') {
      res.writeHead(200, { 'content-type': 'application/json' });
      res.end(JSON.stringify({ ok: true, rooms: rooms.size }));
      return;
    }
    res.writeHead(200, { 'content-type': 'text/plain; charset=utf-8' });
    res.end('Serveur Chahut. Connexion WebSocket sur /ws.\n');
  });

  const wss = new WebSocketServer({ server: httpServer, path: '/ws', maxPayload: LIMITS.maxPayload });

  wss.on('connection', (ws) => {
    ws.isAlive = true;
    ws.window = { start: Date.now(), count: 0 };
    ws.on('pong', () => {
      ws.isAlive = true;
    });
    ws.on('message', (raw) => {
      const now = Date.now();
      if (now - ws.window.start > 1000) ws.window = { start: now, count: 0 };
      if (++ws.window.count > LIMITS.messagesPerSecond) {
        return send(ws, { t: 'error', code: 'rate_limited', message: 'Trop de messages.' });
      }
      let msg;
      try {
        msg = JSON.parse(raw.toString());
      } catch {
        return send(ws, { t: 'error', code: 'bad_json', message: 'Message illisible.' });
      }
      if (!msg || typeof msg !== 'object' || typeof msg.t !== 'string') {
        return send(ws, { t: 'error', code: 'bad_request', message: 'Message sans type.' });
      }
      handleMessage(ws, msg);
    });
    ws.on('close', () => handleClose(ws));
    ws.on('error', () => {});
  });

  const heartbeat = setInterval(() => {
    for (const ws of wss.clients) {
      if (!ws.isAlive) {
        ws.terminate();
        continue;
      }
      ws.isAlive = false;
      ws.ping();
    }
    sweep();
  }, 30_000);
  heartbeat.unref();

  return {
    httpServer,
    rooms,
    sweep,
    listen(port, host) {
      return new Promise((resolve) => httpServer.listen(port, host, () => resolve(httpServer.address())));
    },
    close() {
      clearInterval(heartbeat);
      for (const ws of wss.clients) ws.terminate();
      return new Promise((resolve) => wss.close(() => httpServer.close(() => resolve())));
    },
  };
}
