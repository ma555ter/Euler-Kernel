import base64
import json
import os
import socket
from urllib.request import Request, urlopen
from euler_kernel import EulerDB, EulerServer, EulerGateway
from euler_kernel.web import _ws_encode_text, _ws_recv_frame

def main():
    db = EulerDB(max_clusters=100)
    srv = EulerServer(db, port=0)
    srv.start(background=True)

    gw = EulerGateway(tcp_host="127.0.0.1", tcp_port=srv.port, http_host="127.0.0.1", http_port=0)
    gw.start(background=True)
    base_url = f"http://127.0.0.1:{gw.http_port}"

    # 1812 % 125 == 62 -> попадает в центр горизонта (2,2,2) и отскакивает на уровень 2
    req_put = Request(
        base_url + "/api/put",
        data=json.dumps({"key": 1812, "value": "0xCAFEBABE12345678"}).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    with urlopen(req_put) as resp:
        put_res = json.loads(resp.read().decode("utf-8"))
        assert put_res["ok"] and put_res["depth"] == 2

    with urlopen(base_url + "/api/get?key=1812") as resp:
        get_res = json.loads(resp.read().decode("utf-8"))
        assert get_res["found"] and get_res["hex"] == "0xCAFEBABE12345678"

    with socket.create_connection(("127.0.0.1", gw.http_port), timeout=3.0) as ws:
        ws_key = base64.b64encode(os.urandom(16)).decode("utf-8")
        handshake = (
            f"GET /ws HTTP/1.1\r\n"
            f"Host: 127.0.0.1:{gw.http_port}\r\n"
            f"Upgrade: websocket\r\n"
            f"Connection: Upgrade\r\n"
            f"Sec-WebSocket-Key: {ws_key}\r\n"
            f"Sec-WebSocket-Version: 13\r\n\r\n"
        )
        ws.sendall(handshake.encode("utf-8"))
        raw_hdr = b""
        while b"\r\n\r\n" not in raw_hdr:
            raw_hdr += ws.recv(1024)
        assert b"101 Switching Protocols" in raw_hdr

        ws.sendall(_ws_encode_text(json.dumps({"cmd": "trace", "key": 1812})))
        opcode, payload = _ws_recv_frame(ws)
        assert opcode == 0x01
        ws_res = json.loads(payload.decode("utf-8"))
        i0, i1 = 0, 1
        assert ws_res["type"] == "trace" and len(ws_res["hops"]) == 2
        assert ws_res["hops"][i0]["is_horizon"] and ws_res["hops"][i1]["status"] == "MATCH"

    print(f"HTTP REST & RFC-6455 WebSocket 3D Gateway verified on port {gw.http_port}!")
    gw.stop()
    srv.stop()

if __name__ == "__main__":
    main()

import os; os._exit(0)
