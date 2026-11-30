// EMPED Zero-Dependency WebSocket Room-Code Relay Server (Node.js 18+)
// Run locally:  node relay_server/server.mjs
// Internet URL: cloudflared tunnel --url http://localhost:8765  (or deploy to Render / Fly.io)

import http from "node:http";
import crypto from "node:crypto";

const PORT = Number(process.env.PORT || 8765);
const CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"; // no 0/O/1/I ambiguity
const MAX_ROOM_SIZE = 4;

const rooms = new Map(); // code -> { hostId, nextPeerId, peers: Map<id, Peer> }

function genRoomCode() {
  for (let attempt = 0; attempt < 50; attempt++) {
    let code = "";
    for (let i = 0; i < 4; i++) {
      code += CODE_CHARS[crypto.randomInt(0, CODE_CHARS.length)];
    }
    if (!rooms.has(code)) return code;
  }
  return String(crypto.randomInt(1000, 9999));
}

// Minimal RFC 6455 WebSocket frame encoder (server -> client, unmasked text frame)
function encodeWsText(str) {
  const payload = Buffer.from(str, "utf8");
  const len = payload.length;
  let header;
  if (len < 126) {
    header = Buffer.alloc(2);
    header[0] = 0x81; // FIN + text opcode
    header[1] = len;
  } else if (len < 65536) {
    header = Buffer.alloc(4);
    header[0] = 0x81;
    header[1] = 126;
    header.writeUInt16BE(len, 2);
  } else {
    header = Buffer.alloc(10);
    header[0] = 0x81;
    header[1] = 127;
    header.writeBigUInt64BE(BigInt(len), 2);
  }
  return Buffer.concat([header, payload]);
}

function encodeWsPong(payload) {
  const len = Math.min(payload.length, 125);
  const header = Buffer.from([0x8a, len]);
  return Buffer.concat([header, payload.subarray(0, len)]);
}

function encodeWsPing() {
  return Buffer.from([0x89, 0x00]);
}

function sendJson(peer, obj) {
  if (!peer || peer.closed || peer.socket.destroyed) return;
  try {
    peer.socket.write(encodeWsText(JSON.stringify(obj)));
  } catch {
    // ignore broken pipe
  }
}

function peerListForRoom(room) {
  const list = [];
  for (const p of room.peers.values()) {
    list.push({ peer_id: p.id, name: p.name, is_host: p.id === room.hostId });
  }
  return list;
}

function leaveRoom(peer) {
  if (!peer.roomCode) return;
  const code = peer.roomCode;
  peer.roomCode = null;
  const room = rooms.get(code);
  if (!room) return;

  room.peers.delete(peer.id);
  const hostClosed = peer.id === room.hostId;
  if (hostClosed || room.peers.size === 0) {
    for (const other of room.peers.values()) {
      sendJson(other, { t: "peer_left", peer_id: peer.id, host_closed: true, peers: [] });
      other.roomCode = null;
    }
    rooms.delete(code);
    console.log(`[ROOM ${code}] closed (host left or empty)`);
  } else {
    const peers = peerListForRoom(room);
    for (const other of room.peers.values()) {
      sendJson(other, { t: "peer_left", peer_id: peer.id, host_closed: false, peers });
    }
    console.log(`[ROOM ${code}] peer ${peer.id} left (${room.peers.size} remaining)`);
  }
}

function handleMessage(peer, rawText) {
  let msg;
  try {
    msg = JSON.parse(rawText);
  } catch {
    return;
  }

  const t = msg.t;
  if (t === "create") {
    leaveRoom(peer);
    const code = genRoomCode();
    const room = { hostId: 1, nextPeerId: 2, peers: new Map() };
    peer.id = 1;
    peer.name = String(msg.name || "방장").slice(0, 20);
    peer.roomCode = code;
    room.peers.set(1, peer);
    rooms.set(code, room);
    console.log(`[ROOM ${code}] created by ${peer.name}`);
    sendJson(peer, { t: "created", code, peer_id: 1, peers: peerListForRoom(room) });
    return;
  }

  if (t === "join") {
    leaveRoom(peer);
    const code = String(msg.code || "").trim().toUpperCase();
    const room = rooms.get(code);
    if (!room) {
      sendJson(peer, { t: "error", message: `방 코드 '${code}' 를 찾을 수 없습니다.` });
      return;
    }
    if (room.peers.size >= MAX_ROOM_SIZE) {
      sendJson(peer, { t: "error", message: `방 '${code}' 인원이 가득 찼습니다 (최대 ${MAX_ROOM_SIZE}명).` });
      return;
    }
    const assignedId = room.nextPeerId++;
    peer.id = assignedId;
    peer.name = String(msg.name || `플레이어${assignedId}`).slice(0, 20);
    peer.roomCode = code;
    room.peers.set(assignedId, peer);
    const peers = peerListForRoom(room);
    console.log(`[ROOM ${code}] peer ${assignedId} (${peer.name}) joined (${room.peers.size}/${MAX_ROOM_SIZE})`);
    sendJson(peer, { t: "joined", code, peer_id: assignedId, peers });
    for (const other of room.peers.values()) {
      if (other.id !== assignedId) {
        sendJson(other, { t: "peer_joined", peer_id: assignedId, name: peer.name, peers });
      }
    }
    return;
  }

  if (t === "relay") {
    if (!peer.roomCode) return;
    const room = rooms.get(peer.roomCode);
    if (!room) return;
    const to = Number(msg.to || 0);
    const envelope = { t: "msg", from: peer.id, data: msg.data };
    if (to === 0) {
      for (const other of room.peers.values()) {
        if (other.id !== peer.id) sendJson(other, envelope);
      }
    } else {
      const target = room.peers.get(to);
      if (target) sendJson(target, envelope);
    }
    return;
  }

  if (t === "leave") {
    leaveRoom(peer);
  }
}

const server = http.createServer((req, res) => {
  res.setHeader("Access-Control-Allow-Origin", "*");
  if (req.url === "/health" || req.url === "/") {
    res.writeHead(200, { "Content-Type": "application/json" });
    res.end(JSON.stringify({ status: "ok", service: "emped-relay", rooms: rooms.size }));
    return;
  }
  res.writeHead(404);
  res.end("Not Found");
});

const allPeers = new Set();
setInterval(() => {
  const ping = encodeWsPing();
  for (const p of allPeers) {
    if (p.closed || p.socket.destroyed) {
      allPeers.delete(p);
      continue;
    }
    try {
      p.socket.write(ping);
    } catch {
      allPeers.delete(p);
    }
  }
}, 25000).unref();

server.on("upgrade", (req, socket) => {
  const key = req.headers["sec-websocket-key"];
  if (!key) {
    socket.destroy();
    return;
  }
  const accept = crypto
    .createHash("sha1")
    .update(key + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11")
    .digest("base64");

  socket.write(
    "HTTP/1.1 101 Switching Protocols\r\n" +
      "Upgrade: websocket\r\n" +
      "Connection: Upgrade\r\n" +
      `Sec-WebSocket-Accept: ${accept}\r\n\r\n`
  );
  socket.setNoDelay(true);

  const peer = { id: 0, name: "", roomCode: null, socket, closed: false, buf: Buffer.alloc(0) };
  allPeers.add(peer);

  socket.on("data", (chunk) => {
    peer.buf = Buffer.concat([peer.buf, chunk]);
    while (peer.buf.length >= 2) {
      const b0 = peer.buf[0];
      const b1 = peer.buf[1];
      const opcode = b0 & 0x0f;
      const masked = (b1 & 0x80) !== 0;
      let payloadLen = b1 & 0x7f;
      let offset = 2;

      if (payloadLen === 126) {
        if (peer.buf.length < 4) return;
        payloadLen = peer.buf.readUInt16BE(2);
        offset = 4;
      } else if (payloadLen === 127) {
        if (peer.buf.length < 10) return;
        payloadLen = Number(peer.buf.readBigUInt64BE(2));
        offset = 10;
      }

      const maskLen = masked ? 4 : 0;
      if (peer.buf.length < offset + maskLen + payloadLen) return;

      let payload = peer.buf.subarray(offset + maskLen, offset + maskLen + payloadLen);
      if (masked) {
        const mask = peer.buf.subarray(offset, offset + 4);
        const unmasked = Buffer.alloc(payloadLen);
        for (let i = 0; i < payloadLen; i++) {
          unmasked[i] = payload[i] ^ mask[i & 3];
        }
        payload = unmasked;
      }
      peer.buf = peer.buf.subarray(offset + maskLen + payloadLen);

      if (opcode === 0x08) {
        // Close
        peer.closed = true;
        leaveRoom(peer);
        socket.end();
        return;
      } else if (opcode === 0x09) {
        // Ping -> Pong
        socket.write(encodeWsPong(payload));
      } else if (opcode === 0x01) {
        // Text frame
        handleMessage(peer, payload.toString("utf8"));
      }
    }
  });

  socket.on("close", () => {
    peer.closed = true;
    allPeers.delete(peer);
    leaveRoom(peer);
  });
  socket.on("error", () => {
    peer.closed = true;
    allPeers.delete(peer);
    leaveRoom(peer);
  });
});

server.listen(PORT, "0.0.0.0", () => {
  console.log(`EMPED Room-Code Relay listening on ws://0.0.0.0:${PORT}`);
});
