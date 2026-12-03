#!/usr/bin/env node
// EMPED Deterministic WebSocket Latency / Jitter / Packet-Loss Proxy (Zero Dependencies, Node.js 18+)
// Sits in front of relay_server/server.mjs to reproduce realistic WAN conditions (e.g. Render Singapore
// 100ms / 150ms RTT, +-30ms jitter, 2% packet loss) for Host & Joiner headless QA and benchmarks.
//
// Usage:
//   node tools/latency_proxy.mjs --listen 18766 --target 18765 --rtt 100 --jitter 30 --loss 2 --seed 20261203

import http from "node:http";
import net from "node:net";

function parseCliArgs(argv) {
  const out = {};
  for (let i = 2; i < argv.length; i++) {
    const k = argv[i];
    if (!k.startsWith("--")) continue;
    const key = k.slice(2);
    const next = argv[i + 1];
    if (next !== undefined && !next.startsWith("--")) {
      out[key] = next;
      i++;
    } else {
      out[key] = "true";
    }
  }
  return out;
}

const cli = parseCliArgs(process.argv);
const LISTEN_HOST = cli["host"] || process.env.PROXY_HOST || "127.0.0.1";
const LISTEN_PORT = Number(cli["listen"] || process.env.PROXY_LISTEN_PORT || 18766);
const TARGET_HOST = cli["target-host"] || process.env.PROXY_TARGET_HOST || "127.0.0.1";
const TARGET_PORT = Number(cli["target"] || process.env.PROXY_TARGET_PORT || 18765);

// Deterministic Mulberry32 PRNG so QA runs are 100% reproducible across machines
function makePrng(seedInt) {
  let state = (Number(seedInt) >>> 0) || 0x13579bdf;
  return function nextRand() {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = Math.imul(state ^ (state >>> 15), 1 | state);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

let config = {
  rtt_ms: Math.max(0, Number(cli["rtt"] ?? process.env.PROXY_RTT_MS ?? 100)),
  jitter_ms: Math.max(0, Number(cli["jitter"] ?? process.env.PROXY_JITTER_MS ?? 30)),
  loss_pct: Math.max(0, Math.min(50, Number(cli["loss"] ?? process.env.PROXY_LOSS_PCT ?? 2))),
  seed: Number(cli["seed"] ?? process.env.PROXY_SEED ?? 20261203) >>> 0,
  allow_reorder: String(cli["reorder"] ?? process.env.PROXY_ALLOW_REORDER ?? "false") === "true",
};

let rand = makePrng(config.seed);

let stats = createEmptyStats();

function createEmptyStats() {
  return {
    c2s_frames: 0,
    s2c_frames: 0,
    c2s_dropped: 0,
    s2c_dropped: 0,
    c2s_bytes: 0,
    s2c_bytes: 0,
    in_frames: 0,
    in_bytes: 0,
    in_dropped: 0,
    snap_frames: 0,
    snap_bytes: 0,
    snap_dropped: 0,
    burst_coalesced_frames: 0,
    reordered_frames: 0,
  };
}

function resetStats(reseed = true) {
  stats = createEmptyStats();
  if (reseed) {
    rand = makePrng(config.seed);
  }
}

// Each leg (Client->Proxy->Relay and Relay->Proxy->Client) applies half of RTT +- half of RTT jitter,
// so Client<->Relay RTT = rtt_ms +- jitter_ms, and PeerA->Relay->PeerB one-way = rtt_ms +- jitter_ms.
function sampleLegDelayMs() {
  const halfRtt = config.rtt_ms * 0.5;
  const halfJitter = config.jitter_ms * 0.5;
  const offset = halfJitter > 0 ? (rand() * 2.0 - 1.0) * halfJitter : 0.0;
  return Math.max(0, Math.round(halfRtt + offset));
}

function shouldDropPacket() {
  if (config.loss_pct <= 0) return false;
  return rand() * 100.0 < config.loss_pct;
}

// Extract complete RFC 6455 frames from a TCP byte stream without corrupting framing
function extractWsFrames(buf) {
  const frames = [];
  let offset = 0;

  while (buf.length - offset >= 2) {
    const b0 = buf[offset];
    const b1 = buf[offset + 1];
    const fin = (b0 & 0x80) !== 0;
    const opcode = b0 & 0x0f;
    const masked = (b1 & 0x80) !== 0;
    let payloadLen = b1 & 0x7f;
    let hdrLen = 2;

    if (payloadLen === 126) {
      if (buf.length - offset < 4) break;
      payloadLen = buf.readUInt16BE(offset + 2);
      hdrLen = 4;
    } else if (payloadLen === 127) {
      if (buf.length - offset < 10) break;
      payloadLen = Number(buf.readBigUInt64BE(offset + 2));
      hdrLen = 10;
    }

    const maskLen = masked ? 4 : 0;
    const totalLen = hdrLen + maskLen + payloadLen;
    if (buf.length - offset < totalLen) break;

    const rawFrame = Buffer.from(buf.subarray(offset, offset + totalLen));
    let decodedText = null;
    if (opcode === 0x01 && fin) {
      const payloadSlice = buf.subarray(offset + hdrLen + maskLen, offset + totalLen);
      if (masked) {
        const mask = buf.subarray(offset + hdrLen, offset + hdrLen + 4);
        const unmasked = Buffer.allocUnsafe(payloadLen);
        for (let i = 0; i < payloadLen; i++) {
          unmasked[i] = payloadSlice[i] ^ mask[i & 3];
        }
        decodedText = unmasked.toString("utf8");
      } else {
        decodedText = payloadSlice.toString("utf8");
      }
    }

    frames.push({ rawFrame, opcode, fin, totalLen, decodedText });
    offset += totalLen;
  }

  return {
    frames,
    remainder: offset > 0 ? Buffer.from(buf.subarray(offset)) : buf,
  };
}

function classifyGameFrame(decodedText) {
  if (!decodedText) return "other";
  // Fast substring check before JSON.parse to keep proxy overhead < 0.05ms
  if (decodedText.includes('"k":"in"') || decodedText.includes('"k": "in"')) {
    try {
      const obj = JSON.parse(decodedText);
      if (obj?.t === "relay" && obj?.data?.k === "in") return "in";
      if (obj?.t === "msg" && obj?.data?.k === "in") return "in";
    } catch {
      return "other";
    }
  } else if (decodedText.includes('"k":"snap"') || decodedText.includes('"k": "snap"')) {
    try {
      const obj = JSON.parse(decodedText);
      if (obj?.t === "relay" && obj?.data?.k === "snap") return "snap";
      if (obj?.t === "msg" && obj?.data?.k === "snap") return "snap";
    } catch {
      return "other";
    }
  }
  return "other";
}

function readJsonBody(req) {
  return new Promise((resolve, reject) => {
    const chunks = [];
    let size = 0;
    req.on("data", (c) => {
      size += c.length;
      if (size > 65536) {
        reject(new Error("Body too large"));
        req.destroy();
        return;
      }
      chunks.push(c);
    });
    req.on("end", () => {
      try {
        const txt = Buffer.concat(chunks).toString("utf8").trim();
        resolve(txt ? JSON.parse(txt) : {});
      } catch (e) {
        reject(e);
      }
    });
    req.on("error", reject);
  });
}

function sendJson(res, code, obj) {
  res.writeHead(code, {
    "Content-Type": "application/json; charset=utf-8",
    "Access-Control-Allow-Origin": "*",
    "Cache-Control": "no-store",
  });
  res.end(JSON.stringify(obj));
}

const activeTimers = new Set();

function scheduleDelivery(delayMs, fn) {
  if (delayMs <= 0) {
    fn();
    return;
  }
  const timer = setTimeout(() => {
    activeTimers.delete(timer);
    fn();
  }, delayMs);
  activeTimers.add(timer);
}

const server = http.createServer(async (req, res) => {
  if (req.method === "OPTIONS") {
    res.writeHead(204, {
      "Access-Control-Allow-Origin": "*",
      "Access-Control-Allow-Methods": "GET, POST, PATCH, DELETE, OPTIONS",
      "Access-Control-Allow-Headers": "Content-Type",
    });
    res.end();
    return;
  }

  const parsedUrl = new URL(req.url || "/", "http://localhost");
  const pathname = parsedUrl.pathname.replace(/\/+$/, "") || "/";

  if (pathname === "/proxy-stats" && req.method === "GET") {
    sendJson(res, 200, { ok: true, config, stats });
    return;
  }

  if (pathname === "/proxy-config" && req.method === "POST") {
    try {
      const body = await readJsonBody(req);
      if (body.rtt_ms !== undefined) config.rtt_ms = Math.max(0, Number(body.rtt_ms) || 0);
      if (body.jitter_ms !== undefined) config.jitter_ms = Math.max(0, Number(body.jitter_ms) || 0);
      if (body.loss_pct !== undefined) {
        config.loss_pct = Math.max(0, Math.min(50, Number(body.loss_pct) || 0));
      }
      if (body.seed !== undefined) config.seed = Number(body.seed) >>> 0;
      if (body.allow_reorder !== undefined) config.allow_reorder = Boolean(body.allow_reorder);
      if (body.reset_stats !== false) {
        resetStats(true);
      }
      sendJson(res, 200, { ok: true, config, stats });
    } catch (err) {
      sendJson(res, 400, { ok: false, error: String(err?.message || err) });
    }
    return;
  }

  // Forward all standard HTTP endpoints (/health, /rooms, /api/ideas) with simulated RTT
  const reqChunks = [];
  req.on("data", (c) => reqChunks.push(c));
  req.on("end", () => {
    const bodyBuf = Buffer.concat(reqChunks);
    const upDelay = sampleLegDelayMs();
    scheduleDelivery(upDelay, () => {
      const proxyReq = http.request(
        {
          hostname: TARGET_HOST,
          port: TARGET_PORT,
          path: req.url,
          method: req.method,
          headers: { ...req.headers, host: `${TARGET_HOST}:${TARGET_PORT}` },
        },
        (proxyRes) => {
          const resChunks = [];
          proxyRes.on("data", (c) => resChunks.push(c));
          proxyRes.on("end", () => {
            const downDelay = sampleLegDelayMs();
            const resBody = Buffer.concat(resChunks);
            scheduleDelivery(downDelay, () => {
              if (!res.writableEnded) {
                res.writeHead(proxyRes.statusCode || 502, proxyRes.headers);
                res.end(resBody);
              }
            });
          });
        }
      );
      proxyReq.on("error", (err) => {
        if (!res.writableEnded) {
          sendJson(res, 502, { error: "Upstream relay unreachable", detail: err.message });
        }
      });
      if (bodyBuf.length > 0) proxyReq.write(bodyBuf);
      proxyReq.end();
    });
  });
});

server.on("upgrade", (req, clientSocket, head) => {
  clientSocket.setNoDelay(true);
  const upstreamSocket = net.connect(TARGET_PORT, TARGET_HOST);
  upstreamSocket.setNoDelay(true);

  let handshakeComplete = false;
  let upstreamHandshakeBuf = Buffer.alloc(0);
  let c2sBuf = Buffer.alloc(0);
  let s2cBuf = Buffer.alloc(0);
  let closed = false;
  let c2sLatestDeliverAt = 0;
  let s2cLatestDeliverAt = 0;

  function teardown() {
    if (closed) return;
    closed = true;
    if (!clientSocket.destroyed) clientSocket.destroy();
    if (!upstreamSocket.destroyed) upstreamSocket.destroy();
  }

  clientSocket.on("error", teardown);
  upstreamSocket.on("error", teardown);
  clientSocket.on("close", teardown);
  upstreamSocket.on("close", teardown);

  function forwardFrames(frames, direction) {
    const isC2S = direction === "c2s";
    const dstSocket = isC2S ? upstreamSocket : clientSocket;

    for (const f of frames) {
      if (isC2S) {
        stats.c2s_frames++;
        stats.c2s_bytes += f.totalLen;
      } else {
        stats.s2c_frames++;
        stats.s2c_bytes += f.totalLen;
      }

      const kind = classifyGameFrame(f.decodedText);
      if (kind === "in") {
        stats.in_frames++;
        stats.in_bytes += f.totalLen;
      } else if (kind === "snap") {
        stats.snap_frames++;
        stats.snap_bytes += f.totalLen;
      }

      // Apply simulated packet loss strictly to high-frequency game traffic ("in" & "snap")
      // while keeping WS control frames (close/ping/pong) and reliable room setup frames intact.
      if ((kind === "in" || kind === "snap") && shouldDropPacket()) {
        if (isC2S) stats.c2s_dropped++;
        else stats.s2c_dropped++;
        if (kind === "in") stats.in_dropped++;
        if (kind === "snap") stats.snap_dropped++;
        continue;
      }

      const delayMs = sampleLegDelayMs();
      const now = performance.now();
      let deliverAt = now + delayMs;
      if (isC2S) {
        if (deliverAt < c2sLatestDeliverAt) {
          if (config.allow_reorder) {
            stats.reordered_frames++;
          } else {
            deliverAt = c2sLatestDeliverAt;
            stats.burst_coalesced_frames++;
          }
        }
        c2sLatestDeliverAt = Math.max(c2sLatestDeliverAt, deliverAt);
      } else {
        if (deliverAt < s2cLatestDeliverAt) {
          if (config.allow_reorder) {
            stats.reordered_frames++;
          } else {
            deliverAt = s2cLatestDeliverAt;
            stats.burst_coalesced_frames++;
          }
        }
        s2cLatestDeliverAt = Math.max(s2cLatestDeliverAt, deliverAt);
      }

      // Close frames flush after pending queued frames so orderly shutdown never races
      const effectiveDelay =
        f.opcode === 0x08
          ? Math.max(0, Math.ceil((isC2S ? c2sLatestDeliverAt : s2cLatestDeliverAt) - now) + 5)
          : Math.max(0, Math.round(deliverAt - now));

      scheduleDelivery(effectiveDelay, () => {
        if (closed || dstSocket.destroyed) return;
        try {
          dstSocket.write(f.rawFrame);
        } catch {
          teardown();
        }
      });
    }
  }

  function onClientPayload(chunk) {
    if (closed || chunk.length === 0) return;
    c2sBuf = Buffer.concat([c2sBuf, chunk]);
    const parsed = extractWsFrames(c2sBuf);
    c2sBuf = parsed.remainder;
    if (parsed.frames.length > 0) {
      forwardFrames(parsed.frames, "c2s");
    }
  }

  function onUpstreamPayload(chunk) {
    if (closed || chunk.length === 0) return;
    if (!handshakeComplete) {
      upstreamHandshakeBuf = Buffer.concat([upstreamHandshakeBuf, chunk]);
      const idx = upstreamHandshakeBuf.indexOf("\r\n\r\n");
      if (idx < 0) return;
      handshakeComplete = true;
      const respHead = upstreamHandshakeBuf.subarray(0, idx + 4);
      const rest = upstreamHandshakeBuf.subarray(idx + 4);
      upstreamHandshakeBuf = Buffer.alloc(0);

      scheduleDelivery(sampleLegDelayMs(), () => {
        if (closed || clientSocket.destroyed) return;
        clientSocket.write(respHead);
        if (rest.length > 0) {
          onUpstreamPayload(rest);
        }
      });
      return;
    }

    s2cBuf = Buffer.concat([s2cBuf, chunk]);
    const parsed = extractWsFrames(s2cBuf);
    s2cBuf = parsed.remainder;
    if (parsed.frames.length > 0) {
      forwardFrames(parsed.frames, "s2c");
    }
  }

  upstreamSocket.on("connect", () => {
    let rawReq = `${req.method} ${req.url} HTTP/${req.httpVersion}\r\n`;
    for (let i = 0; i < req.rawHeaders.length; i += 2) {
      rawReq += `${req.rawHeaders[i]}: ${req.rawHeaders[i + 1]}\r\n`;
    }
    rawReq += "\r\n";

    scheduleDelivery(sampleLegDelayMs(), () => {
      if (closed || upstreamSocket.destroyed) return;
      upstreamSocket.write(rawReq);
      if (head && head.length > 0) {
        onClientPayload(head);
      }
      clientSocket.on("data", onClientPayload);
    });
  });

  upstreamSocket.on("data", onUpstreamPayload);
});

server.listen(LISTEN_PORT, LISTEN_HOST, () => {
  console.log(
    `EMPED Latency Proxy listening on ws://${LISTEN_HOST}:${LISTEN_PORT} -> ws://${TARGET_HOST}:${TARGET_PORT} ` +
      `(rtt=${config.rtt_ms}ms, jitter=+-${config.jitter_ms}ms, loss=${config.loss_pct}%, seed=${config.seed})`
  );
});

function shutdown() {
  for (const t of activeTimers) clearTimeout(t);
  activeTimers.clear();
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(0), 200).unref();
}

process.on("SIGINT", shutdown);
process.on("SIGTERM", shutdown);
