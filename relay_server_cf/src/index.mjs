// EMPED Ultra-Low-Latency Cloudflare Workers + Durable Objects Relay (Seoul / APAC Edge)
// 100% protocol-compatible with relay_server/server.mjs & scripts/net_manager.gd.
// Uses SQLite-backed Durable Objects + WebSocket Hibernation API (Free-Plan compatible).

import { DurableObject } from "cloudflare:workers";

const CODE_CHARS = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
const MAX_ROOM_SIZE = 4;
const MAX_IDEAS = 200;
const MAX_IDEA_TEXT_CHARS = 2000;
const MAX_IDEA_BODY_BYTES = 32 * 1024;
const HUB_NAME = "emped-relay-live-v2";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, POST, PATCH, DELETE, OPTIONS",
  "Access-Control-Allow-Headers": "Content-Type",
  "Cache-Control": "no-store",
};

function jsonResponse(payload, status = 200) {
  return new Response(JSON.stringify(payload), {
    status,
    headers: {
      ...CORS_HEADERS,
      "Content-Type": "application/json; charset=utf-8",
      "X-Content-Type-Options": "nosniff",
    },
  });
}

function formatKstMinute(isoOrMs = Date.now()) {
  const ms = typeof isoOrMs === "number" ? isoOrMs : Date.parse(isoOrMs) || Date.now();
  const kst = new Date(ms + 9 * 60 * 60 * 1000);
  const yyyy = kst.getUTCFullYear();
  const mm = String(kst.getUTCMonth() + 1).padStart(2, "0");
  const dd = String(kst.getUTCDate()).padStart(2, "0");
  const hh = String(kst.getUTCHours()).padStart(2, "0");
  const mi = String(kst.getUTCMinutes()).padStart(2, "0");
  return `${yyyy}-${mm}-${dd} ${hh}:${mi}`;
}

function normalizeMode(raw) {
  const s = String(raw ?? "").trim().toUpperCase();
  if (s === "2V2" || s === "TEAM" || s === "TEAM_2V2" || s === "3") return "2v2";
  if (s === "FFA" || s === "FFA_4P" || s === "4P" || s === "2") return "FFA";
  if (s === "1V1" || s === "DUEL" || s === "DUEL_1V1" || s === "1") return "1v1";
  return "1v1";
}

function normalizeTeam(raw) {
  if (raw === 0 || raw === "0") return { team: "BLUE", teamId: 0 };
  if (raw === 1 || raw === "1") return { team: "RED", teamId: 1 };
  const s = String(raw ?? "").trim().toUpperCase();
  if (s === "BLUE" || s === "B") return { team: "BLUE", teamId: 0 };
  if (s === "RED" || s === "R") return { team: "RED", teamId: 1 };
  return { team: "NONE", teamId: -1 };
}

function clampNonNegInt(raw, fallback = 0, max = 999) {
  const n = Number(raw);
  if (!Number.isFinite(n)) return fallback;
  return Math.max(0, Math.min(max, Math.trunc(n)));
}

function randomInt(max) {
  const arr = new Uint32Array(1);
  crypto.getRandomValues(arr);
  return arr[0] % max;
}

export class EmpedRelayHub extends DurableObject {
  constructor(ctx, env) {
    super(ctx, env);
    this.startedAt = Date.now();
    this.rooms = new Map(); // code -> Room
    this.wsToPeer = new Map(); // WebSocket -> peer object

    ctx.blockConcurrencyWhile(async () => {
      this.ctx.storage.sql.exec(`
        CREATE TABLE IF NOT EXISTS ideas (
          id TEXT PRIMARY KEY,
          author TEXT NOT NULL,
          category TEXT NOT NULL,
          text TEXT NOT NULL,
          status TEXT NOT NULL,
          created_at TEXT NOT NULL,
          created_kst TEXT NOT NULL,
          updated_at TEXT NOT NULL
        )
      `);
      // Rebuild in-memory rooms/peers if waking from WebSocket hibernation
      this._hydrateFromSockets();
    });
  }

  _hydrateFromSockets() {
    const sockets = this.ctx.getWebSockets();
    for (const ws of sockets) {
      const att = ws.deserializeAttachment();
      if (!att || typeof att !== "object") continue;
      const peer = {
        ws,
        id: Number(att.id || 0),
        name: String(att.name || ""),
        roomCode: att.roomCode || null,
        ready: Boolean(att.ready),
        team: String(att.team || "NONE"),
        teamId: Number(att.teamId ?? -1),
        style: Number(att.style || 0),
        acc: Number(att.acc || 0),
      };
      this.wsToPeer.set(ws, peer);
      if (peer.roomCode && peer.id > 0) {
        let room = this.rooms.get(peer.roomCode);
        if (!room) {
          room = {
            code: peer.roomCode,
            title: String(att.roomTitle || `${peer.name}의 대전방`),
            mode: normalizeMode(att.roomMode || "1v1"),
            maxPlayers: clampNonNegInt(att.roomMaxPlayers, MAX_ROOM_SIZE, MAX_ROOM_SIZE) || MAX_ROOM_SIZE,
            isPublic: att.roomIsPublic === undefined ? true : Boolean(att.roomIsPublic),
            inGame: Boolean(att.roomInGame),
            stage: clampNonNegInt(att.roomStage, 0, 99),
            hostId: Number(att.roomHostId || peer.id),
            nextPeerId: Math.max(2, peer.id + 1),
            createdAt: Number(att.roomCreatedAt || Date.now()),
            peers: new Map(),
          };
          this.rooms.set(peer.roomCode, room);
        }
        room.peers.set(peer.id, peer);
        if (peer.id >= room.nextPeerId) room.nextPeerId = peer.id + 1;
      }
    }
  }

  _persistPeer(peer) {
    try {
      const room = peer.roomCode ? this.rooms.get(peer.roomCode) : null;
      peer.ws.serializeAttachment({
        id: peer.id,
        name: peer.name,
        roomCode: peer.roomCode,
        ready: peer.ready,
        team: peer.team,
        teamId: peer.teamId,
        style: peer.style,
        acc: peer.acc,
        roomTitle: room?.title || "",
        roomMode: room?.mode || "1v1",
        roomMaxPlayers: room?.maxPlayers || MAX_ROOM_SIZE,
        roomIsPublic: room ? room.isPublic : true,
        roomInGame: room ? room.inGame : false,
        roomStage: room ? room.stage : 0,
        roomHostId: room ? room.hostId : 0,
        roomCreatedAt: room ? room.createdAt : 0,
      });
    } catch {
      // socket may already be closing
    }
  }

  _genRoomCode() {
    for (let attempt = 0; attempt < 50; attempt++) {
      let code = "";
      for (let i = 0; i < 4; i++) {
        code += CODE_CHARS[randomInt(CODE_CHARS.length)];
      }
      if (!this.rooms.has(code)) return code;
    }
    return String(1000 + randomInt(9000));
  }

  _autoAssignTeam(room) {
    if (room.mode !== "2v2") return { team: "NONE", teamId: -1 };
    let blue = 0;
    let red = 0;
    for (const p of room.peers.values()) {
      if (p.team === "BLUE") blue++;
      else if (p.team === "RED") red++;
    }
    return blue <= red ? { team: "BLUE", teamId: 0 } : { team: "RED", teamId: 1 };
  }

  _sendJson(peer, obj) {
    if (!peer || !peer.ws) return;
    try {
      peer.ws.send(JSON.stringify(obj));
    } catch {
      // ignore broken pipe
    }
  }

  _broadcastRoom(room, obj, excludePeerId = 0) {
    const raw = JSON.stringify(obj);
    for (const p of room.peers.values()) {
      if (excludePeerId && p.id === excludePeerId) continue;
      try {
        p.ws.send(raw);
      } catch {
        // ignore broken pipe
      }
    }
  }

  _peerList(room) {
    const list = [];
    for (const p of room.peers.values()) {
      list.push({
        peer_id: p.id,
        name: p.name,
        is_host: p.id === room.hostId,
        ready: p.ready,
        team: p.team,
        team_id: p.teamId,
        style: p.style,
        acc: p.acc,
      });
    }
    return list;
  }

  _roomSummary(room) {
    const hostPeer = room.peers.get(room.hostId);
    return {
      code: room.code,
      title: room.title,
      mode: room.mode,
      players: room.peers.size,
      max_players: room.maxPlayers,
      count_text: `${room.peers.size}/${room.maxPlayers}`,
      host_id: room.hostId,
      host_name: hostPeer ? hostPeer.name : "",
      is_public: room.isPublic,
      in_game: room.inGame,
      stage: room.stage,
      rev: room.rev || 1,
      created_at: room.createdAt,
    };
  }

  _listPublicRooms(modeFilter = "") {
    const cleanFilter = String(modeFilter ?? "").trim();
    const hasFilter = cleanFilter !== "" && cleanFilter.toUpperCase() !== "ALL";
    const wantMode = hasFilter ? normalizeMode(cleanFilter) : "";

    const list = [];
    for (const room of this.rooms.values()) {
      if (!room.isPublic || room.peers.size === 0) continue;
      if (hasFilter && room.mode !== wantMode) continue;
      list.push(this._roomSummary(room));
    }
    list.sort((a, b) => {
      if (a.in_game !== b.in_game) return a.in_game ? 1 : -1;
      return b.created_at - a.created_at;
    });
    return list;
  }

  _leaveRoom(peer) {
    if (!peer || !peer.roomCode) return;
    const code = peer.roomCode;
    peer.roomCode = null;
    this._persistPeer(peer);
    const room = this.rooms.get(code);
    if (!room) return;

    room.peers.delete(peer.id);
    room.rev = (room.rev || 1) + 1;
    if (room.peers.size === 0) {
      this.rooms.delete(code);
      return;
    }

    const wasHost = peer.id === room.hostId;
    if (wasHost) {
      const nextHost = room.peers.values().next().value;
      room.hostId = nextHost.id;
      for (const p of room.peers.values()) this._persistPeer(p);
      const peers = this._peerList(room);
      const summary = this._roomSummary(room);
      this._broadcastRoom(room, {
        t: "peer_left",
        peer_id: peer.id,
        host_closed: false,
        host_migrated: true,
        old_host_id: peer.id,
        new_host_id: nextHost.id,
        new_host_name: nextHost.name,
        host_id: room.hostId,
        room: summary,
        peers,
      });
      this._broadcastRoom(room, {
        t: "host_migrated",
        old_host_id: peer.id,
        new_host_id: nextHost.id,
        new_host_name: nextHost.name,
        host_id: room.hostId,
        room: summary,
        peers,
      });
    } else {
      const peers = this._peerList(room);
      const summary = this._roomSummary(room);
      this._broadcastRoom(room, {
        t: "peer_left",
        peer_id: peer.id,
        host_closed: false,
        host_migrated: false,
        host_id: room.hostId,
        room: summary,
        peers,
      });
    }
  }

  async fetch(request) {
    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    const upgrade = (request.headers.get("Upgrade") || "").toLowerCase();
    if (upgrade === "websocket") {
      const pair = new WebSocketPair();
      const [client, server] = Object.values(pair);
      this.ctx.acceptWebSocket(server);
      const peer = {
        ws: server,
        id: 0,
        name: "",
        roomCode: null,
        ready: false,
        team: "NONE",
        teamId: -1,
        style: 0,
        acc: 0,
      };
      this.wsToPeer.set(server, peer);
      this._persistPeer(peer);
      return new Response(null, { status: 101, webSocket: client });
    }

    const url = new URL(request.url);
    const pathname = url.pathname.replace(/\/+$/, "") || "/";

    if (pathname === "/health" || pathname === "/") {
      const colo = request.cf?.colo || "edge";
      return jsonResponse({
        status: "ok",
        service: "emped-relay-cf",
        edge_colo: colo,
        rooms: this.rooms.size,
        peers: this.ctx.getWebSockets().length,
        uptime_sec: Math.floor((Date.now() - this.startedAt) / 1000),
      });
    }

    if (pathname === "/rooms") {
      const modeFilter = url.searchParams.get("mode") || "";
      const list = this._listPublicRooms(modeFilter);
      return jsonResponse({
        rooms: list,
        total: list.length,
        timestamp: Date.now(),
      });
    }

    if (pathname === "/api/ideas") {
      return this._handleIdeasRoot(request, url);
    }

    if (pathname.startsWith("/api/ideas/")) {
      return this._handleIdeasItem(request, pathname.slice("/api/ideas/".length));
    }

    return jsonResponse({ error: "Not Found" }, 404);
  }

  async _handleIdeasRoot(request, url) {
    if (request.method === "GET") {
      const statusFilter = String(url.searchParams.get("status") || "").trim().toLowerCase();
      const allRows = this.ctx.storage.sql
        .exec("SELECT id, author, category, text, status, created_at, created_kst, updated_at FROM ideas ORDER BY created_at DESC LIMIT ?", MAX_IDEAS)
        .toArray();
      const filtered =
        statusFilter === "open" || statusFilter === "done"
          ? allRows.filter((item) => item.status === statusFilter)
          : allRows;
      return jsonResponse({ ok: true, ideas: filtered, total: allRows.length });
    }

    if (request.method === "POST") {
      const raw = await request.text();
      if (raw.length > MAX_IDEA_BODY_BYTES) {
        return jsonResponse({ ok: false, error: "Request body too large" }, 413);
      }
      let body = {};
      try {
        body = raw.trim() ? JSON.parse(raw) : {};
      } catch {
        return jsonResponse({ ok: false, error: "Invalid JSON" }, 400);
      }
      const text = String(body.text ?? "").trim().slice(0, MAX_IDEA_TEXT_CHARS);
      if (!text) return jsonResponse({ ok: false, error: "내용을 입력해주세요." }, 400);
      const author = String(body.author ?? "익명").trim().slice(0, 40) || "익명";
      const category = String(body.category ?? "일반").trim().slice(0, 40) || "일반";
      const nowIso = new Date().toISOString();
      const randHex = randomInt(65536).toString(16).padStart(4, "0");
      const idea = {
        id: `idea_${Date.now()}_${randHex}`,
        author,
        category,
        text,
        status: "open",
        created_at: nowIso,
        created_kst: formatKstMinute(nowIso),
        updated_at: nowIso,
      };
      this.ctx.storage.sql.exec(
        "INSERT INTO ideas (id, author, category, text, status, created_at, created_kst, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
        idea.id, idea.author, idea.category, idea.text, idea.status, idea.created_at, idea.created_kst, idea.updated_at
      );
      return jsonResponse({ ok: true, idea });
    }

    return jsonResponse({ ok: false, error: "Method Not Allowed" }, 405);
  }

  async _handleIdeasItem(request, rawId) {
    let targetId = rawId.trim();
    try {
      targetId = decodeURIComponent(rawId).trim();
    } catch {
      // keep raw
    }
    if (!targetId || targetId.includes("/")) {
      return jsonResponse({ ok: false, error: "Invalid idea id" }, 400);
    }
    const existing = this.ctx.storage.sql
      .exec("SELECT id, author, category, text, status, created_at, created_kst, updated_at FROM ideas WHERE id = ?", targetId)
      .toArray()[0];
    if (!existing) {
      return jsonResponse({ ok: false, error: "Not found" }, 404);
    }
    if (request.method === "PATCH") {
      let body = {};
      try {
        const raw = await request.text();
        body = raw.trim() ? JSON.parse(raw) : {};
      } catch {
        return jsonResponse({ ok: false, error: "Invalid JSON" }, 400);
      }
      let nextStatus = existing.status === "done" ? "open" : "done";
      if (body.status !== undefined) {
        const reqStatus = String(body.status).trim().toLowerCase();
        if (reqStatus !== "open" && reqStatus !== "done") {
          return jsonResponse({ ok: false, error: "status must be 'open' or 'done'" }, 400);
        }
        nextStatus = reqStatus;
      }
      const updatedAt = new Date().toISOString();
      this.ctx.storage.sql.exec("UPDATE ideas SET status = ?, updated_at = ? WHERE id = ?", nextStatus, updatedAt, targetId);
      return jsonResponse({ ok: true, idea: { ...existing, status: nextStatus, updated_at: updatedAt } });
    }
    if (request.method === "DELETE") {
      this.ctx.storage.sql.exec("DELETE FROM ideas WHERE id = ?", targetId);
      return jsonResponse({ ok: true, id: targetId, deleted: true });
    }
    return jsonResponse({ ok: false, error: "Method Not Allowed" }, 405);
  }

  webSocketMessage(ws, message) {
    const rawText = typeof message === "string" ? message : new TextDecoder().decode(message);
    let msg;
    try {
      msg = JSON.parse(rawText);
    } catch {
      return;
    }
    if (!msg || typeof msg !== "object") return;

    let peer = this.wsToPeer.get(ws);
    if (!peer) {
      this._hydrateFromSockets();
      peer = this.wsToPeer.get(ws);
      if (!peer) {
        peer = { ws, id: 0, name: "", roomCode: null, ready: false, team: "NONE", teamId: -1, style: 0, acc: 0 };
        this.wsToPeer.set(ws, peer);
      }
    }

    const t = msg.t;

    // 1) Instant RTT Ping/Pong echo
    if (t === "ping") {
      this._sendJson(peer, {
        t: "pong",
        ts: msg.ts ?? 0,
        seq: Number(msg.seq || 0),
        server_ts: Date.now(),
      });
      return;
    }

    // 2) Public Room List
    if (t === "list_rooms") {
      const list = this._listPublicRooms(msg.mode || "");
      this._sendJson(peer, { t: "room_list", rooms: list, total: list.length, ts: Date.now() });
      return;
    }

    // 3) Create Room
    if (t === "create") {
      this._leaveRoom(peer);
      const code = this._genRoomCode();
      const hostName = String(msg.name || "방장").trim().slice(0, 20) || "방장";
      const mode = normalizeMode(msg.mode || "1v1");
      const defaultMax = mode === "1v1" && msg.max_players !== undefined ? 2 : MAX_ROOM_SIZE;
      const requestedMax = Number(msg.max_players ?? defaultMax);
      const maxPlayers = Number.isFinite(requestedMax)
        ? Math.max(2, Math.min(MAX_ROOM_SIZE, Math.trunc(requestedMax)))
        : MAX_ROOM_SIZE;
      const rawTitle = String(msg.title || "").trim().slice(0, 40);
      const title = rawTitle || `${hostName}의 대전방`;
      const isPublic = msg.is_public === undefined ? true : Boolean(msg.is_public);
      const stage = clampNonNegInt(msg.stage, 0, 99);
      const teamInfo =
        msg.team !== undefined
          ? normalizeTeam(msg.team)
          : mode === "2v2"
            ? { team: "BLUE", teamId: 0 }
            : { team: "NONE", teamId: -1 };

      const room = {
        code,
        title,
        mode,
        maxPlayers,
        isPublic,
        inGame: false,
        stage,
        hostId: 1,
        nextPeerId: 2,
        rev: 1,
        createdAt: Date.now(),
        peers: new Map(),
      };

      peer.id = 1;
      peer.name = hostName;
      peer.roomCode = code;
      peer.ready = false;
      peer.team = teamInfo.team;
      peer.teamId = teamInfo.teamId;
      peer.style = clampNonNegInt(msg.style, 0);
      peer.acc = clampNonNegInt(msg.acc, 0);

      room.peers.set(1, peer);
      this.rooms.set(code, room);
      this._persistPeer(peer);

      this._sendJson(peer, {
        t: "created",
        code,
        peer_id: 1,
        host_id: 1,
        room: this._roomSummary(room),
        peers: this._peerList(room),
      });
      return;
    }

    // 4) Join Room
    if (t === "join") {
      this._leaveRoom(peer);
      const code = String(msg.code || "").trim().toUpperCase();
      const room = this.rooms.get(code);
      if (!room) {
        this._sendJson(peer, { t: "error", message: `방 코드 '${code}' 를 찾을 수 없습니다.` });
        return;
      }
      if (room.peers.size >= room.maxPlayers) {
        this._sendJson(peer, { t: "error", message: `방 '${code}' 인원이 가득 찼습니다 (최대 ${room.maxPlayers}명).` });
        return;
      }
      const assignedId = room.nextPeerId++;
      peer.id = assignedId;
      peer.name = String(msg.name || `플레이어${assignedId}`).trim().slice(0, 20) || `플레이어${assignedId}`;
      peer.roomCode = code;
      peer.ready = false;
      const teamInfo = msg.team !== undefined ? normalizeTeam(msg.team) : this._autoAssignTeam(room);
      peer.team = teamInfo.team;
      peer.teamId = teamInfo.teamId;
      peer.style = clampNonNegInt(msg.style, 0);
      peer.acc = clampNonNegInt(msg.acc, 0);

      room.peers.set(assignedId, peer);
      room.rev = (room.rev || 1) + 1;
      this._persistPeer(peer);

      const peers = this._peerList(room);
      const summary = this._roomSummary(room);
      this._sendJson(peer, { t: "joined", code, peer_id: assignedId, host_id: room.hostId, room: summary, peers });
      this._broadcastRoom(
        room,
        { t: "peer_joined", peer_id: assignedId, name: peer.name, host_id: room.hostId, room: summary, peers },
        assignedId
      );
      return;
    }

    if (!peer.roomCode) return;
    const room = this.rooms.get(peer.roomCode);
    if (!room) return;

    // 5) Hot-path Game Packet Relay (checked first for minimal latency!)
    if (t === "relay") {
      const envelope = { t: "msg", from: peer.id, data: msg.data };
      if (msg.to === "host") {
        const hostTarget = room.peers.get(room.hostId);
        if (hostTarget && hostTarget.id !== peer.id) this._sendJson(hostTarget, envelope);
        return;
      }
      const to = Number(msg.to || 0);
      if (to === 0) {
        this._broadcastRoom(room, envelope, peer.id);
      } else {
        let target = room.peers.get(to);
        if (!target && to === 1 && room.hostId !== peer.id) {
          target = room.peers.get(room.hostId);
        }
        if (target) this._sendJson(target, envelope);
      }
      return;
    }

    if (t === "chat") {
      const text = String(msg.text ?? "").trim().slice(0, 200);
      if (!text) return;
      this._broadcastRoom(room, { t: "chat", peer_id: peer.id, name: peer.name, team: peer.team, text, ts: Date.now() });
      return;
    }

    if (t === "ready") {
      peer.ready = msg.ready === undefined ? !peer.ready : Boolean(msg.ready);
      room.rev = (room.rev || 1) + 1;
      this._persistPeer(peer);
      this._broadcastRoom(room, {
        t: "peer_state",
        peer_id: peer.id,
        change: "ready",
        ready: peer.ready,
        room: this._roomSummary(room),
        peers: this._peerList(room),
      });
      return;
    }

    if (t === "team") {
      const ti = normalizeTeam(msg.team);
      peer.team = ti.team;
      peer.teamId = ti.teamId;
      room.rev = (room.rev || 1) + 1;
      this._persistPeer(peer);
      this._broadcastRoom(room, {
        t: "peer_state",
        peer_id: peer.id,
        change: "team",
        team: peer.team,
        team_id: peer.teamId,
        room: this._roomSummary(room),
        peers: this._peerList(room),
      });
      return;
    }

    if (t === "loadout") {
      if (msg.style !== undefined) peer.style = clampNonNegInt(msg.style, peer.style);
      if (msg.acc !== undefined) peer.acc = clampNonNegInt(msg.acc, peer.acc);
      room.rev = (room.rev || 1) + 1;
      this._persistPeer(peer);
      this._broadcastRoom(room, {
        t: "peer_state",
        peer_id: peer.id,
        change: "loadout",
        style: peer.style,
        acc: peer.acc,
        room: this._roomSummary(room),
        peers: this._peerList(room),
      });
      return;
    }

    if (t === "lobby_state") {
      if (msg.ready !== undefined) peer.ready = Boolean(msg.ready);
      if (msg.team !== undefined) {
        const ti = normalizeTeam(msg.team);
        peer.team = ti.team;
        peer.teamId = ti.teamId;
      }
      if (msg.style !== undefined) peer.style = clampNonNegInt(msg.style, peer.style);
      if (msg.acc !== undefined) peer.acc = clampNonNegInt(msg.acc, peer.acc);
      if (msg.name !== undefined) {
        const nextName = String(msg.name).trim().slice(0, 20);
        if (nextName) peer.name = nextName;
      }
      this._persistPeer(peer);
      this._broadcastRoom(room, {
        t: "peer_state",
        peer_id: peer.id,
        change: "lobby_state",
        room: this._roomSummary(room),
        peers: this._peerList(room),
      });
      return;
    }

    if (t === "room_update") {
      if (peer.id !== room.hostId) {
        this._sendJson(peer, { t: "error", message: "방 설정은 방장만 변경할 수 있습니다." });
        return;
      }
      if (msg.title !== undefined) {
        const nextTitle = String(msg.title).trim().slice(0, 40);
        if (nextTitle) room.title = nextTitle;
      }
      if (msg.mode !== undefined) room.mode = normalizeMode(msg.mode);
      if (msg.max_players !== undefined) {
        const mp = Number(msg.max_players);
        if (Number.isFinite(mp)) {
          room.maxPlayers = Math.max(room.peers.size, Math.min(MAX_ROOM_SIZE, Math.max(2, Math.trunc(mp))));
        }
      }
      if (msg.is_public !== undefined) room.isPublic = Boolean(msg.is_public);
      if (msg.in_game !== undefined) room.inGame = Boolean(msg.in_game);
      if (msg.stage !== undefined) room.stage = clampNonNegInt(msg.stage, room.stage, 99);
      for (const p of room.peers.values()) this._persistPeer(p);
      this._broadcastRoom(room, {
        t: "room_updated",
        code: room.code,
        room: this._roomSummary(room),
        peers: this._peerList(room),
      });
      return;
    }

    if (t === "leave") {
      this._leaveRoom(peer);
    }
  }

  webSocketClose(ws) {
    const peer = this.wsToPeer.get(ws);
    if (peer) {
      this._leaveRoom(peer);
      this.wsToPeer.delete(ws);
    }
  }

  webSocketError(ws) {
    const peer = this.wsToPeer.get(ws);
    if (peer) {
      this._leaveRoom(peer);
      this.wsToPeer.delete(ws);
    }
  }
}

export default {
  async fetch(request, env) {
    const id = env.RELAY_HUB.idFromName(HUB_NAME);
    // Let Cloudflare colocate the Durable Object directly at the ingress PoP (avoids cross-ocean double-hop!)
    const stub = env.RELAY_HUB.get(id);
    return stub.fetch(request);
  },
};
