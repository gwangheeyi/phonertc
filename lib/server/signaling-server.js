// npm init -y && npm i ws
const WebSocket = require('ws');
const wss = new WebSocket.Server({ port: 8081 });

const rooms = new Map(); // roomId -> Set<WebSocket>

function peers(room) {
  if (!rooms.has(room)) rooms.set(room, new Set());
  return rooms.get(room);
}

wss.on('connection', ws => {
  let myRoom = null;
  ws.on('message', raw => {
    try {
      const msg = JSON.parse(raw.toString());
      if (msg.type === 'join') {
        myRoom = msg.room;
        peers(myRoom).add(ws);
        ws.send(JSON.stringify({ type: 'joined', room: myRoom }));
        return;
      }
      if (!myRoom) return;
      for (const peer of peers(myRoom)) {
        if (peer !== ws && peer.readyState === WebSocket.OPEN) {
          peer.send(JSON.stringify(msg));
        }
      }
    } catch {}
  });
  ws.on('close', () => {
    if (!myRoom) return;
    const p = peers(myRoom);
    p.delete(ws);
    for (const peer of p) {
      if (peer.readyState === WebSocket.OPEN) {
        peer.send(JSON.stringify({ type: 'leave', room: myRoom }));
      }
    }
  });
});

console.log('WS signaling on ws://0.0.0.0:8081');
