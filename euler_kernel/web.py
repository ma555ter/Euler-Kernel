import argparse
import base64
import hashlib
import json
import struct
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse, parse_qs
from .core import EulerDB
from .net import EulerServer, EulerClient
from .dashboard import DASHBOARD_HTML

WS_MAGIC = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"

def _parse_int(val) -> int:
    if isinstance(val, int):
        return val
    return int(str(val), 0)

def _ws_encode_text(text: str) -> bytes:
    data = text.encode("utf-8")
    length = len(data)
    if length < 126:
        return struct.pack("!BB", 0x81, length) + data
    elif length < 65536:
        return struct.pack("!BBH", 0x81, 126, length) + data
    else:
        return struct.pack("!BBQ", 0x81, 127, length) + data

def _ws_recv_frame(sock):
    hdr = sock.recv(2)
    if len(hdr) < 2:
        return None, None
    b0, b1 = hdr[0], hdr[1]
    opcode = b0 & 0x0F
    masked = (b1 & 0x80) != 0
    length = b1 & 0x7F
    if length == 126:
        ext = sock.recv(2)
        if len(ext) < 2:
            return None, None
        length, = struct.unpack("!H", ext)
    elif length == 127:
        ext = sock.recv(8)
        if len(ext) < 8:
            return None, None
        length, = struct.unpack("!Q", ext)

    mask_key = sock.recv(4) if masked else b""
    payload = bytearray()
    while len(payload) < length:
        chunk = sock.recv(length - len(payload))
        if not chunk:
            return None, None
        payload.extend(chunk)

    if masked:
        for i in range(length):
            payload[i] ^= mask_key[i & 3]
    return opcode, bytes(payload)

class EulerGateway:
    def __init__(self, tcp_host: str = "127.0.0.1", tcp_port: int = 7168, http_host: str = "127.0.0.1", http_port: int = 8080):
        self.tcp_host = tcp_host
        self.tcp_port = tcp_port
        self.http_host = http_host
        self.http_port = http_port
        self._httpd = None

    def _exec_command(self, cmd: str, key_raw=0, val_raw=0) -> dict:
        with EulerClient(self.tcp_host, self.tcp_port) as client:
            if cmd == "put":
                k = _parse_int(key_raw)
                v = _parse_int(val_raw)
                depth = client.put(k, v)
                st = client.stats()
                return {"type": "put", "ok": depth > 0, "key": k, "depth": depth, "stats": st}
            elif cmd == "get":
                k = _parse_int(key_raw)
                res = client.get(k)
                return {
                    "type": "get",
                    "key": k,
                    "found": res is not None,
                    "value": res,
                    "hex": f"0x{res:016X}" if res is not None else None,
                }
            elif cmd == "trace":
                k = _parse_int(key_raw)
                hops = client.trace(k)
                return {"type": "trace", "key": k, "hops": hops}
            elif cmd == "stats":
                st = client.stats()
                return {"type": "stats", "stats": st}
            else:
                return {"type": "error", "error": f"Unknown command: {cmd}"}

    def start(self, background: bool = True):
        gateway = self
        i0 = 0

        class Handler(BaseHTTPRequestHandler):
            def log_message(self, format, *args):
                pass

            def _send_json(self, obj: dict, code: int = 200):
                body = json.dumps(obj).encode("utf-8")
                self.send_response(code)
                self.send_header("Content-Type", "application/json; charset=utf-8")
                self.send_header("Content-Length", str(len(body)))
                self.end_headers()
                self.wfile.write(body)

            def do_GET(self):
                parsed = urlparse(self.path)
                if parsed.path == "/ws" and self.headers.get("Upgrade", "").lower() == "websocket":
                    self._handle_ws()
                    return

                if parsed.path == "/":
                    body = DASHBOARD_HTML.encode("utf-8")
                    self.send_response(200)
                    self.send_header("Content-Type", "text/html; charset=utf-8")
                    self.send_header("Content-Length", str(len(body)))
                    self.end_headers()
                    self.wfile.write(body)
                elif parsed.path == "/api/stats":
                    self._send_json(gateway._exec_command("stats"))
                elif parsed.path == "/api/get":
                    qs = parse_qs(parsed.query)
                    key_list = qs.get("key", [])
                    if not key_list:
                        self._send_json({"error": "Missing key"}, 400)
                        return
                    self._send_json(gateway._exec_command("get", key_list[i0]))
                elif parsed.path == "/api/trace":
                    qs = parse_qs(parsed.query)
                    key_list = qs.get("key", [])
                    if not key_list:
                        self._send_json({"error": "Missing key"}, 400)
                        return
                    self._send_json(gateway._exec_command("trace", key_list[i0]))
                else:
                    self._send_json({"error": "Not found"}, 404)

            def do_POST(self):
                parsed = urlparse(self.path)
                if parsed.path == "/api/put":
                    length = int(self.headers.get("Content-Length", "0"))
                    data = json.loads(self.rfile.read(length).decode("utf-8"))
                    res = gateway._exec_command("put", data.get("key", 0), data.get("value", 0))
                    self._send_json(res)
                else:
                    self._send_json({"error": "Not found"}, 404)

            def _handle_ws(self):
                ws_key = self.headers.get("Sec-WebSocket-Key", "")
                accept = base64.b64encode(
                    hashlib.sha1((ws_key + WS_MAGIC).encode("utf-8")).digest()
                ).decode("utf-8")
                self.send_response(101, "Switching Protocols")
                self.send_header("Upgrade", "websocket")
                self.send_header("Connection", "Upgrade")
                self.send_header("Sec-WebSocket-Accept", accept)
                self.end_headers()

                sock = self.connection
                while True:
                    opcode, payload = _ws_recv_frame(sock)
                    if opcode is None or opcode == 0x08:
                        break
                    if opcode == 0x01:
                        req = json.loads(payload.decode("utf-8"))
                        res = gateway._exec_command(
                            req.get("cmd", ""), req.get("key", 0), req.get("value", 0)
                        )
                        sock.sendall(_ws_encode_text(json.dumps(res)))

        self._httpd = ThreadingHTTPServer((self.http_host, self.http_port), Handler)
        _, self.http_port = self._httpd.server_address
        if background:
            t = threading.Thread(target=self._httpd.serve_forever, daemon=True)
            t.start()
        else:
            self._httpd.serve_forever()

    def stop(self):
        if self._httpd is not None:
            self._httpd.shutdown()
            self._httpd.server_close()

def main(argv=None):
    parser = argparse.ArgumentParser(prog="euler-web", description="Euler-Kernel HTTP / WebSocket 3D Gateway")
    parser.add_argument("--http-host", default="127.0.0.1", help="HTTP bind host")
    parser.add_argument("--http-port", type=int, default=8080, help="HTTP bind port")
    parser.add_argument("--tcp-host", default="127.0.0.1", help="Upstream EulerServer host")
    parser.add_argument("--tcp-port", type=int, default=7168, help="Upstream EulerServer port")
    parser.add_argument("--standalone", action="store_true", help="Run embedded EulerDB + TCP server")
    parser.add_argument("--clusters", type=int, default=2000, help="Max 5x5x5 clusters in standalone mode")
    args = parser.parse_args(argv)

    server = None
    if args.standalone:
        db = EulerDB(max_clusters=args.clusters)
        server = EulerServer(db, host="127.0.0.1", port=0)
        server.start(background=True)
        tcp_host, tcp_port = "127.0.0.1", server.port
    else:
        tcp_host, tcp_port = args.tcp_host, args.tcp_port

    gw = EulerGateway(tcp_host=tcp_host, tcp_port=tcp_port, http_host=args.http_host, http_port=args.http_port)
    print(f"Euler-Kernel 3D Web Dashboard running at http://{args.http_host}:{args.http_port}")
    try:
        gw.start(background=False)
    except KeyboardInterrupt:
        print("\nShutting down gateway...")
    finally:
        gw.stop()
        if server is not None:
            server.stop()

if __name__ == "__main__":
    main()
