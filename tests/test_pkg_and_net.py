from euler_kernel import EulerDB, EulerServer, EulerClient

def main():
    db = EulerDB(max_clusters=200)
    k_horizon = 62
    k_lvl2 = 62 + 125 * 14
    db[k_horizon] = 0xAAAAAAAAAAAAAAAA
    db[k_lvl2] = 0xBBBBBBBBBBBBBBBB

    server = EulerServer(db, host="127.0.0.1", port=0)
    server.start(background=True)

    with EulerClient("127.0.0.1", server.port) as client:
        hops = client.trace(k_lvl2)
        assert len(hops) == 2
        i0, i1 = 0, 1
        h0, h1 = hops[i0], hops[i1]
        assert h0["coords"] == (2, 2, 2) and h0["is_horizon"] and h0["status"] == "BOUNCE_COLLISION"
        assert h1["coords"] == (4, 2, 0) and h1["status"] == "MATCH"
        assert h1["payload"] == 0xBBBBBBBBBBBBBBBB
        print(f"Remote binary OP_TRACE verified over TCP port {server.port} ({len(hops)} hops)!")

    server.stop()

if __name__ == "__main__":
    main()
