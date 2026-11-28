import argparse
import shlex
import sys
from .core import EulerDB
from .net import EulerServer, EulerClient

BANNER = """
╔══════════════════════════════════════════════════════════════╗
║   Euler-Kernel CLI v2.1.0 — Klein-Fano Fractal DB Console    ║
║   Commands: PUT | GET | TRACE | STATS | PEERS | SAVE | EXIT  ║
╚══════════════════════════════════════════════════════════════╝
"""

def parse_u64(token: str) -> int:
    val = int(token, 0)
    if val < 0 or val > 0xFFFFFFFFFFFFFFFF:
        raise ValueError("Value out of 64-bit unsigned range")
    return val

def format_trace(key: int, hops: list):
    print(f"Trajectory for key={key} (0x{key:016X}):")
    last_idx = len(hops) - 1
    for i, h in enumerate(hops):
        x, y, z = h["coords"]
        horizon_tag = " [HORIZON e7]" if h["is_horizon"] else ""
        branch = "└──" if i == last_idx else "├──"
        print(
            f"  {branch} Lvl {h['level']} | Klein({x},{y},{z}) idx={h['idx']:3d}{horizon_tag} | "
            f"!i[ph={h['phase']}, mod4={h['mod_4']}, {h['direction']}, {h['entropy']}, "
            f"c24={h['cycle_24']}/24, c21={h['cycle_21']}/21] | "
            f"O(e0={h['e0']}, e7={h['e7']}) -> {h['status']}"
        )
        if h["status"] == "MATCH":
            print(f"      └── PAYLOAD: {h['payload']} (0x{h['payload']:016X})")

def run_repl(client: EulerClient, local_db: EulerDB = None, local_srv: EulerServer = None):
    print(BANNER.strip())
    mode_str = "standalone embedded server" if local_db is not None else "remote TCP binary client"
    print(f"[mode: {mode_str} | remote TRACE & replication enabled]")
    print()

    i0, i1, i2 = 0, 1, 2

    while True:
        try:
            line = input("euler> ").strip()
        except (EOFError, KeyboardInterrupt):
            print("\nClosing session...")
            break

        if not line:
            continue

        try:
            parts = shlex.split(line)
        except ValueError as e:
            print(f"Syntax error: {e}")
            continue

        cmd = parts[i0].upper()

        try:
            if cmd in ("EXIT", "QUIT"):
                break
            elif cmd == "HELP":
                print("  PUT [key] [value]   Store 64-bit key/value & replicate to peers")
                print("  GET [key]           Retrieve 8-byte payload by key")
                print("  TRACE [key]         Visualize Klein-Fano fractal trajectory")
                print("  STATS               Show active 5x5x5 Klein clusters & memory")
                if local_srv is not None:
                    print("  PEERS               Show replication peers & packet counters")
                    print("  SAVE [path]         Zero-copy dump arena to binary file")
                    print("  LOAD [path]         Load dump & rebase pointers via ASM")
                print("  EXIT                Quit CLI")
            elif cmd == "PUT":
                if len(parts) != 3:
                    print("Usage: PUT [key] [value]")
                    continue
                key = parse_u64(parts[i1])
                val = parse_u64(parts[i2])
                depth = client.put(key, val)
                if depth > 0:
                    print(f"OK (fractal depth: lvl {depth})")
                else:
                    print("ERR: Arena capacity exceeded (OOM)")
            elif cmd == "GET":
                if len(parts) != 2:
                    print("Usage: GET [key]")
                    continue
                key = parse_u64(parts[i1])
                res = client.get(key)
                if res is not None:
                    print(f"VAL: {res} (0x{res:016X})")
                else:
                    print("(nil)")
            elif cmd == "TRACE":
                if len(parts) != 2:
                    print("Usage: TRACE [key]")
                    continue
                key = parse_u64(parts[i1])
                hops = client.trace(key)
                format_trace(key, hops)
            elif cmd == "STATS":
                st = client.stats()
                clusters = st.get("clusters", 0)
                used = st.get("bytes_used", 0)
                v_cells = 125 ** min(clusters, 8)
                v_cap = f"{v_cells:,}" if clusters <= 8 else f"125^{clusters}"
                print(f"  Active 5x5x5 Klein clusters : {clusters}")
                print(f"  Physical arena memory used  : {used:,} bytes ({used / (1024*1024):.2f} MB)")
                print(f"  Virtual fractal capacity    : {v_cap} cells")
            elif cmd == "PEERS":
                if local_srv is None:
                    print("ERR: PEERS is only available in --standalone mode")
                    continue
                print(f"  Local listen port : {local_srv.port}")
                print(f"  Configured peers  : {local_srv.peers}")
                print(f"  Replicated OUT/IN : {local_srv.replicated_out} / {local_srv.replicated_in}")
            elif cmd == "SAVE":
                if local_db is None:
                    print("ERR: SAVE is only available in --standalone mode")
                    continue
                if len(parts) != 2:
                    print("Usage: SAVE [filepath]")
                    continue
                local_db.save(parts[i1])
                print(f"Saved {local_db.arena.offset:,} bytes to '{parts[i1]}'")
            elif cmd == "LOAD":
                if local_db is None:
                    print("ERR: LOAD is only available in --standalone mode")
                    continue
                if len(parts) != 2:
                    print("Usage: LOAD [filepath]")
                    continue
                loaded = EulerDB.load(parts[i1], max_clusters=local_db.pool_size // 21000)
                local_db._pool = loaded._pool
                local_db.arena = loaded.arena
                print(f"Loaded & rebased {local_db.arena.levels} clusters from '{parts[i1]}'")
            else:
                print(f"Unknown command '{cmd}'. Type HELP for commands.")
        except Exception as exc:
            print(f"ERR: {exc}")

def main(argv=None):
    parser = argparse.ArgumentParser(prog="euler-cli", description="Euler-Kernel Interactive Console")
    parser.add_argument("--host", default="127.0.0.1", help="EulerServer host")
    parser.add_argument("--port", type=int, default=7168, help="EulerServer port")
    parser.add_argument("--standalone", action="store_true", help="Start embedded EulerDB + server")
    parser.add_argument("--listen", type=int, default=0, help="Listen port in standalone mode")
    parser.add_argument("--peer", action="append", default=[], help="Replication peer host:port")
    parser.add_argument("--clusters", type=int, default=2000, help="Max 5x5x5 clusters")
    args = parser.parse_args(argv)

    server = None
    db = None

    if args.standalone:
        peers = []
        for p in args.peer:
            h, prt = p.split(":")
            peers.append((h, int(prt)))
        db = EulerDB(max_clusters=args.clusters)
        server = EulerServer(db, host="127.0.0.1", port=args.listen, peers=peers)
        server.start(background=True)
        host, port = "127.0.0.1", server.port
    else:
        host, port = args.host, args.port

    try:
        with EulerClient(host, port) as client:
            run_repl(client, local_db=db, local_srv=server)
    except ConnectionRefusedError:
        print(f"Connection refused at {host}:{port}.", file=sys.stderr)
        sys.exit(1)
    finally:
        if server is not None:
            server.stop()

if __name__ == "__main__":
    main()
