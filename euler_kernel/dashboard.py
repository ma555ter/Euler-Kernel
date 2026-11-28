DASHBOARD_HTML = """<!DOCTYPE html>
<html lang="ru">
<head>
<meta charset="utf-8">
<title>Euler-Kernel — Klein-Fano 3D Gateway</title>
<style>
  :root { --bg: #0b0f17; --panel: #131a26; --border: #233047; --accent: #38bdf8; --gold: #f59e0b; --green: #10b981; --text: #e2e8f0; }
  body { margin: 0; font-family: ui-monospace, SFMono-Regular, Menlo, monospace; background: var(--bg); color: var(--text); display: grid; grid-template-columns: 420px 1fr; height: 100vh; }
  .sidebar { background: var(--panel); border-right: 1px solid var(--border); padding: 18px; display: flex; flex-direction: column; gap: 14px; overflow-y: auto; }
  h1 { font-size: 16px; margin: 0; color: var(--accent); letter-spacing: 0.5px; }
  .badge { font-size: 11px; padding: 2px 7px; border-radius: 4px; background: #1e293b; color: var(--green); border: 1px solid #065f46; }
  .card { background: #0f1520; border: 1px solid var(--border); border-radius: 6px; padding: 12px; }
  .card h2 { font-size: 12px; margin: 0 0 8px 0; color: #94a3b8; text-transform: uppercase; }
  .row { display: flex; gap: 8px; margin-bottom: 8px; }
  input { flex: 1; background: #090d14; border: 1px solid var(--border); color: var(--text); padding: 7px 9px; border-radius: 4px; font-family: inherit; font-size: 12px; }
  button { background: var(--accent); color: #05101c; border: none; padding: 7px 12px; border-radius: 4px; font-weight: bold; cursor: pointer; font-family: inherit; font-size: 12px; }
  button:hover { opacity: 0.9; }
  button.sec { background: #1e293b; color: var(--text); border: 1px solid var(--border); }
  .stats-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 8px; font-size: 12px; }
  .stat-val { font-size: 15px; font-weight: bold; color: var(--accent); }
  #log { font-size: 11px; line-height: 1.5; white-space: pre-wrap; color: #cbd5e1; max-height: 280px; overflow-y: auto; }
  .canvas-wrap { position: relative; display: flex; align-items: center; justify-content: center; overflow: hidden; }
  canvas { width: 100%; height: 100%; cursor: grab; }
  .legend { position: absolute; top: 16px; right: 16px; background: rgba(19,26,38,0.88); border: 1px solid var(--border); padding: 10px 14px; border-radius: 6px; font-size: 11px; }
  .dot { display: inline-block; width: 8px; height: 8px; border-radius: 50%; margin-right: 6px; }
</style>
</head>
<body>
<div class="sidebar">
  <div style="display:flex;justify-content:space-between;align-items:center;">
    <h1>EULER-KERNEL v2.2</h1>
    <span id="ws-status" class="badge">WS: CONNECTING</span>
  </div>
  <div class="card">
    <h2>Кластер 5×5×5 & Арена памяти</h2>
    <div class="stats-grid">
      <div>Кластеров Клейна<div id="st-clusters" class="stat-val">1</div></div>
      <div>Память арены<div id="st-bytes" class="stat-val">21 KB</div></div>
    </div>
  </div>
  <div class="card">
    <h2>Операции БД (64-bit Key / Payload)</h2>
    <div class="row">
      <input id="in-key" placeholder="Key (dec или 0xHEX)" value="1812">
      <input id="in-val" placeholder="Value (0xHEX)" value="0x1122334455667788">
    </div>
    <div class="row">
      <button onclick="sendCmd('put')">PUT</button>
      <button class="sec" onclick="sendCmd('get')">GET</button>
      <button class="sec" onclick="sendCmd('trace')">TRACE 3D</button>
    </div>
  </div>
  <div class="card" style="flex:1;">
    <h2>Траектория Фано-Клейна & Лог</h2>
    <div id="log">Готов к работе. Введите ключ и нажмите PUT / TRACE 3D.</div>
  </div>
</div>
<div class="canvas-wrap">
  <canvas id="kleinCanvas"></canvas>
  <div class="legend">
    <div><span class="dot" style="background:#f59e0b;"></span>Центр (2,2,2) — Горизонт e₇</div>
    <div><span class="dot" style="background:#38bdf8;"></span>Активный узел траектории</div>
    <div><span class="dot" style="background:#10b981;"></span>Совпадение (MATCH)</div>
    <div style="color:#64748b;margin-top:4px;">Тяните мышью для вращения 3D-тора</div>
  </div>
</div>
<script>
let ws;
let activeHops = [];
let rotX = 0.45, rotY = -0.65, dragging = false, lastX = 0, lastY = 0;

function connectWS() {
  const proto = location.protocol === 'https:' ? 'wss://' : 'ws://';
  ws = new WebSocket(proto + location.host + '/ws');
  ws.onopen = () => {
    document.getElementById('ws-status').textContent = 'WS: CONNECTED';
    ws.send(JSON.stringify({cmd: 'stats'}));
  };
  ws.onclose = () => {
    document.getElementById('ws-status').textContent = 'WS: OFFLINE';
    setTimeout(connectWS, 1500);
  };
  ws.onmessage = (ev) => {
    const msg = JSON.parse(ev.data);
    if (msg.stats) {
      document.getElementById('st-clusters').textContent = msg.stats.clusters;
      document.getElementById('st-bytes').textContent = (msg.stats.bytes_used / 1024).toFixed(1) + ' KB';
    }
    if (msg.type === 'put') {
      logMsg(`PUT key=${msg.key} -> OK (fractal depth: lvl ${msg.depth})`);
      sendCmd('trace');
    } else if (msg.type === 'get') {
      logMsg(msg.found ? `GET key=${msg.key} -> ${msg.value} (${msg.hex})` : `GET key=${msg.key} -> (nil)`);
    } else if (msg.type === 'trace') {
      activeHops = msg.hops || [];
      let lines = [`TRACE key=${msg.key} (${activeHops.length} hops):`];
      activeHops.forEach(h => {
        const [x, y, z] = h.coords;
        const hz = h.is_horizon ? ' [HORIZON e7]' : '';
        lines.push(`  Lvl ${h.level}: Klein(${x},${y},${z}) idx=${h.idx}${hz} | !i[ph=${h.phase}, mod4=${h.mod_4}, ${h.direction}, ${h.entropy}] -> ${h.status}`);
      });
      logMsg(lines.join('\\n'));
    }
  };
}
function logMsg(txt) { document.getElementById('log').textContent = txt; }
function sendCmd(cmd) {
  const key = document.getElementById('in-key').value.trim();
  const value = document.getElementById('in-val').value.trim();
  if (ws && ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify({cmd, key, value}));
}
const canvas = document.getElementById('kleinCanvas');
const ctx = canvas.getContext('2d');
canvas.addEventListener('mousedown', e => { dragging = true; lastX = e.clientX; lastY = e.clientY; });
window.addEventListener('mouseup', () => dragging = false);
window.addEventListener('mousemove', e => {
  if (!dragging) return;
  rotY += (e.clientX - lastX) * 0.008; rotX += (e.clientY - lastY) * 0.008;
  lastX = e.clientX; lastY = e.clientY;
});
function project(x, y, z, w, h) {
  const cx = x - 2, cy = y - 2, cz = z - 2;
  const cosY = Math.cos(rotY), sinY = Math.sin(rotY);
  const x1 = cx * cosY - cz * sinY, z1 = cx * sinY + cz * cosY;
  const cosX = Math.cos(rotX), sinX = Math.sin(rotX);
  const y2 = cy * cosX - z1 * sinX, z2 = cy * sinX + z1 * cosX;
  const scale = Math.min(w, h) * 0.13 * (6 / (6 + z2));
  return { sx: w / 2 + x1 * scale, sy: h / 2 + y2 * scale, z: z2 };
}
function render() {
  canvas.width = canvas.clientWidth; canvas.height = canvas.clientHeight;
  ctx.clearRect(0, 0, canvas.width, canvas.height);
  const pts = [];
  for (let z = 0; z < 5; z++)
    for (let y = 0; y < 5; y++)
      for (let x = 0; x < 5; x++)
        pts.push({ x, y, z, ...project(x, y, z, canvas.width, canvas.height) });
  ctx.strokeStyle = 'rgba(56, 189, 248, 0.12)';
  ctx.lineWidth = 1;
  for (let i = 0; i < pts.length; i++) {
    for (let j = i + 1; j < pts.length; j++) {
      if (Math.abs(pts[i].x - pts[j].x) + Math.abs(pts[i].y - pts[j].y) + Math.abs(pts[i].z - pts[j].z) === 1) {
        ctx.beginPath(); ctx.moveTo(pts[i].sx, pts[i].sy); ctx.lineTo(pts[j].sx, pts[j].sy); ctx.stroke();
      }
    }
  }
  pts.sort((a, b) => b.z - a.z);
  for (const p of pts) {
    const hop = activeHops.find(h => h.coords[0] === p.x && h.coords[1] === p.y && h.coords[2] === p.z);
    const isCenter = (p.x === 2 && p.y === 2 && p.z === 2);
    let color = 'rgba(148, 163, 184, 0.35)', r = 3;
    if (isCenter) { color = '#f59e0b'; r = 6.5; }
    if (hop) { color = hop.status === 'MATCH' ? '#10b981' : '#38bdf8'; r = 7.5; }
    ctx.beginPath(); ctx.arc(p.sx, p.sy, r, 0, Math.PI * 2); ctx.fillStyle = color; ctx.fill();
  }
  if (!dragging) rotY += 0.002;
  requestAnimationFrame(render);
}
connectWS(); render();
</script>
</body>
</html>
"""
