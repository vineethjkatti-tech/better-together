"use strict";
// Better Together dumb relay.
// Clients connect over WebSocket, join a room as "host" or "guest", and the
// relay forwards game messages (input / snap / event) verbatim to the paired
// peer. It knows nothing about the game itself.
const http = require("http");
const { WebSocketServer } = require("ws");

const PORT = parseInt(process.env.PORT || "8080", 10);
const MAX_PAYLOAD = 64 * 1024; // 64 KB per message is plenty for game snapshots
const MAX_MSGS_PER_SEC = 2000; // legit traffic is ~50 msg/s per client; this only stops floods
const FORWARD_TYPES = new Set(["input", "snap", "event"]);

// rooms: code -> { host: ws|null, guest: ws|null }
const rooms = new Map();

function send(ws, obj) {
  if (ws && ws.readyState === ws.OPEN) ws.send(JSON.stringify(obj));
}

function attachMeta(ws, room, role) {
  ws._room = room;
  ws._role = role;
  ws._rateCount = 0;
  ws._rateWindowStart = Date.now();
}

function handleJoin(ws, msg) {
  const room = String(msg.room || "").toUpperCase().trim();
  const role = msg.role;
  if (!/^[A-Z0-9]{3,8}$/.test(room) || (role !== "host" && role !== "guest")) {
    send(ws, { t: "error", msg: "invalid join (room code or role)" });
    ws.close(1008, "invalid join");
    return;
  }
  let entry = rooms.get(room);
  if (!entry) {
    entry = { host: null, guest: null };
    rooms.set(room, entry);
  }
  if (entry[role] && entry[role] !== ws) {
    send(ws, { t: "error", msg: "room already has a " + role });
    ws.close(1008, "role taken");
    return;
  }
  entry[role] = ws;
  attachMeta(ws, room, role);
  ws._joined = true;
  console.log(`[relay] ${role} joined room ${room}`);
  if (entry.host && entry.guest) {
    send(entry.host, { t: "paired" });
    send(entry.guest, { t: "paired" });
    console.log(`[relay] room ${room} paired`);
  }
}

function handleForward(ws, raw) {
  // Rate limit: simple fixed-window counter.
  const now = Date.now();
  if (now - ws._rateWindowStart >= 1000) {
    ws._rateWindowStart = now;
    ws._rateCount = 0;
  }
  if (++ws._rateCount > MAX_MSGS_PER_SEC) {
    ws.close(1008, "rate limit");
    return;
  }
  let msg;
  try {
    msg = JSON.parse(raw.toString());
  } catch (e) {
    return; // ignore garbage
  }
  if (!msg || !FORWARD_TYPES.has(msg.t)) return;
  const entry = rooms.get(ws._room);
  if (!entry) return;
  const other = ws._role === "host" ? entry.guest : entry.host;
  if (other && other.readyState === other.OPEN) {
    other.send(raw);
  }
}

function handleClose(ws) {
  if (!ws._joined) return;
  const entry = rooms.get(ws._room);
  if (!entry) return;
  if (entry[ws._role] === ws) {
    entry[ws._role] = null;
    const other = ws._role === "host" ? entry.guest : entry.host;
    if (other) send(other, { t: "peer_gone" });
    if (!entry.host && !entry.guest) rooms.delete(ws._room);
  }
  console.log(`[relay] ${ws._role} left room ${ws._room}`);
}

const httpServer = http.createServer((req, res) => {
  if (req.url === "/" || req.url === "/health") {
    res.writeHead(200, { "Content-Type": "text/plain" });
    res.end("better-together relay ok\n");
  } else {
    res.writeHead(404);
    res.end("not found\n");
  }
});

const wss = new WebSocketServer({ server: httpServer, maxPayload: MAX_PAYLOAD });

wss.on("connection", (ws) => {
  ws._joined = false;
  ws.on("message", (data) => {
    if (!ws._joined) {
      let msg;
      try {
        msg = JSON.parse(data.toString());
      } catch (e) {
        ws.close(1008, "expected join message");
        return;
      }
      if (msg && msg.t === "join") handleJoin(ws, msg);
      else ws.close(1008, "expected join message");
      return;
    }
    handleForward(ws, data);
  });
  ws.on("close", () => handleClose(ws));
  ws.on("error", () => handleClose(ws));
});

httpServer.listen(PORT, "0.0.0.0", () => {
  console.log(`[relay] listening on ws://0.0.0.0:${PORT}`);
});
