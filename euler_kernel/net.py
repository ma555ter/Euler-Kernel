import socket
import struct
import threading
from .core import EulerDB

REQ_FMT = "<BQQ"
REQ_SIZE = struct.calcsize(REQ_FMT)
RESP_FMT = "<BQQ"
RESP_SIZE = struct.calcsize(RESP_FMT)

OP_PUT = 0x01
OP_GET = 0x02
OP_STATS = 0x03

def _recv_exact(sock: socket.socket, n: int) -> bytes:
    buf = bytearray()
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            return b""
        buf.extend(chunk)
    return bytes(buf)

class EulerServer:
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
                elif op == OP_GET:
                    with self._lock:
                        res = self.db.get(key)
                    if res is not None:
                        resp = struct.pack(RESP_FMT, 1, key, res)
                    else:
                        resp = struct.pack(RESP_FMT, 0, key, 0)
                elif op == OP_STATS:
                    with self._lock:
                        st = self.db.stats
                    resp = struct.pack(RESP_FMT, 1, st["clusters"], st["bytes_used"])
                else:
                    resp = struct.pack(RESP_FMT, 0xFF, 0, 0)
                conn.sendall(resp)

class EulerClient:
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

    def close(self):
        self.sock.close()

    def __enter__(self):
        return self

    def __exit__(self, *args):
        self.close()
