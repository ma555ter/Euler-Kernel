import socket
import struct
import threading
from .core import EulerDB

# Базовый 17-байтный фрейм: [1B opcode][8B key][8B value]
REQ_FMT = "<BQQ"
REQ_SIZE = struct.calcsize(REQ_FMT)
RESP_FMT = "<BQQ"
RESP_SIZE = struct.calcsize(RESP_FMT)

# Бинарный фрейм одного узла траектории (35 байт):
# level(I), status_code(B), idx(B), x(B), y(B), z(B),
# phase(B), mod_4(B), dir(B), entropy(B), c24(B), c21(B),
# e0(i), e7(i), payload(Q)
HOP_FMT = "<I11BiiQ"
HOP_SIZE = struct.calcsize(HOP_FMT)

OP_PUT = 0x01
OP_GET = 0x02
OP_STATS = 0x03
OP_TRACE = 0x04

STATUS_TO_CODE = {
    "MATCH": 1,
    "EMPTY": 2,
    "BOUNCE_COLLISION": 3,
    "COLLISION_LEAF": 4,
}
CODE_TO_STATUS = {v: k for k, v in STATUS_TO_CODE.items()}

def _recv_exact(sock: socket.socket, n: int) -> bytes:
    buf = bytearray()
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            return b""
        buf.extend(chunk)
    return bytes(buf)

class EulerServer:
    """Многопоточный бинарный TCP-сервер поверх EulerDB с поддержкой удалённого TRACE."""

    def __init__(self, db: EulerDB, host: str = "127.0.0.1", port: int = 7168):
        self.db = db
        self.host = host
        self.port = port
        self._lock = threading.Lock()
        self._sock = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        self._sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
        self._running = False

    def start(self, background: bool = True):
        self._sock.bind((self.host, self.port))
        self._sock.listen(64)
        _, self.port = self._sock.getsockname()
        self._running = True
        if background:
            t = threading.Thread(target=self._accept_loop, daemon=True)
            t.start()
        else:
            self._accept_loop()

    def stop(self):
        self._running = False
        try:
            self._sock.close()
        except OSError:
            pass

    def _accept_loop(self):
        while self._running:
            try:
                conn, _ = self._sock.accept()
                threading.Thread(target=self._handle_client, args=(conn,), daemon=True).start()
            except OSError:
                break

    def _handle_client(self, conn: socket.socket):
        with conn:
            while self._running:
                data = _recv_exact(conn, REQ_SIZE)
                if not data:
                    break
                op, key, val = struct.unpack(REQ_FMT, data)
                if op == OP_PUT:
                    with self._lock:
                        depth = self.db.put(key, val)
                    resp = struct.pack(RESP_FMT, 1, depth, 0)
                    conn.sendall(resp)
                elif op == OP_GET:
                    with self._lock:
                        res = self.db.get(key)
                    if res is not None:
                        resp = struct.pack(RESP_FMT, 1, key, res)
                    else:
                        resp = struct.pack(RESP_FMT, 0, key, 0)
                    conn.sendall(resp)
                elif op == OP_STATS:
                    with self._lock:
                        st = self.db.stats
                    resp = struct.pack(RESP_FMT, 1, st["clusters"], st["bytes_used"])
                    conn.sendall(resp)
                elif op == OP_TRACE:
                    with self._lock:
                        hops = self.db.trace(key)
                    payload = bytearray(struct.pack(RESP_FMT, 1, len(hops), 0))
                    for h in hops:
                        x, y, z = h["coords"]
                        st_code = STATUS_TO_CODE.get(h["status"], 0)
                        dir_b = 1 if h["direction"] == "archive" else 0
                        ent_b = 1 if h["entropy"] == "bwd" else 0
                        payload.extend(struct.pack(
                            HOP_FMT,
                            h["level"], st_code, h["idx"], x, y, z,
                            h["phase"], h["mod_4"], dir_b, ent_b,
                            h["cycle_24"], h["cycle_21"],
                            h["e0"], h["e7"], h["payload"]
                        ))
                    conn.sendall(bytes(payload))
                else:
                    conn.sendall(struct.pack(RESP_FMT, 0xFF, 0, 0))

class EulerClient:
    """Бинарный TCP-клиент для удалённой работы с Euler-Kernel."""

    def __init__(self, host: str = "127.0.0.1", port: int = 7168):
        self.sock = socket.create_connection((host, port), timeout=5.0)

    def put(self, key: int, value: int) -> int:
        self.sock.sendall(struct.pack(REQ_FMT, OP_PUT, key, value))
        status, depth, _ = struct.unpack(RESP_FMT, _recv_exact(self.sock, RESP_SIZE))
        return depth if status == 1 else 0

    def get(self, key: int):
        self.sock.sendall(struct.pack(REQ_FMT, OP_GET, key, 0))
        status, _, val = struct.unpack(RESP_FMT, _recv_exact(self.sock, RESP_SIZE))
        return val if status == 1 else None

    def stats(self) -> dict:
        self.sock.sendall(struct.pack(REQ_FMT, OP_STATS, 0, 0))
        status, clusters, bytes_used = struct.unpack(RESP_FMT, _recv_exact(self.sock, RESP_SIZE))
        return {"clusters": clusters, "bytes_used": bytes_used} if status == 1 else {}

    def trace(self, key: int) -> list:
        self.sock.sendall(struct.pack(REQ_FMT, OP_TRACE, key, 0))
        status, hop_count, _ = struct.unpack(RESP_FMT, _recv_exact(self.sock, RESP_SIZE))
        if status != 1:
            return []
        hops = []
        for _ in range(hop_count):
            raw_hop = _recv_exact(self.sock, HOP_SIZE)
            (level, st_code, idx, x, y, z, phase, mod_4, dir_b, ent_b,
             c24, c21, e0, e7, payload) = struct.unpack(HOP_FMT, raw_hop)
            hops.append({
                "level": level,
                "idx": idx,
                "coords": (x, y, z),
                "is_horizon": (x, y, z) == (2, 2, 2),
                "phase": phase,
                "mod_4": mod_4,
                "direction": "archive" if dir_b else "unpack",
                "entropy": "bwd" if ent_b else "fwd",
                "cycle_24": c24,
                "cycle_21": c21,
                "e0": e0,
                "e7": e7,
                "payload": payload,
                "status": CODE_TO_STATUS.get(st_code, "UNKNOWN"),
            })
        return hops

    def close(self):
        self.sock.close()

    def __enter__(self):
        return self

    def __exit__(self, *args):
        self.close()
