# Better Together relay server

A dumb WebSocket relay: pairs two game clients by room code and
forwards messages verbatim. No game logic lives here.

## Run locally

```bash
cd server
npm install
node server.js          # listens on ws://0.0.0.0:8080
```

Health check: `curl http://127.0.0.1:8080/health`

## Protocol

Client relay, first message: `{"t":"join","room":"ABCD","role":"host"|"guest"}`

Relay to both clients once paired: `{"t":"paired"}`

Forwarded verbatim to the paired peer: `{"t":"input"|"snap"|"event", ...}`

Relay to survivor on disconnect: `{"t":"peer_gone"}`
