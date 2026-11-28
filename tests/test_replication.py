from euler_kernel import EulerDB, EulerServer, EulerClient

def main():
    db1, db2, db3 = EulerDB(100), EulerDB(100), EulerDB(100)
    srv1 = EulerServer(db1, port=0)
    srv2 = EulerServer(db2, port=0)
    srv3 = EulerServer(db3, port=0)

    srv1.start(background=True)
    srv2.start(background=True)
    srv3.start(background=True)

    # Замыкаем 3 узла в кольцо: Node1 -> Node2 -> Node3 -> Node1
    srv1.add_peer("127.0.0.1", srv2.port)
    srv2.add_peer("127.0.0.1", srv3.port)
    srv3.add_peer("127.0.0.1", srv1.port)

    with EulerClient("127.0.0.1", srv1.port) as c1:
        for i in range(1, 101):
            assert c1.put(i * 125 + 7, i ^ 0xF00DBABE) >= 1

    with EulerClient("127.0.0.1", srv2.port) as c2, EulerClient("127.0.0.1", srv3.port) as c3:
        for i in range(1, 101):
            key = i * 125 + 7
            expected = i ^ 0xF00DBABE
            assert c2.get(key) == expected, f"Node 2 missing key {key}"
            assert c3.get(key) == expected, f"Node 3 missing key {key}"

        hops = c3.trace(125 + 7)
        i0 = 0
        assert hops[i0]["status"] == "MATCH"

    # На каждом узле ровно 100 исходящих репликаций, а волна гасится на Node1 без шторма
    assert srv1.replicated_out == 100 and srv1.replicated_in == 0
    assert srv2.replicated_out == 100 and srv2.replicated_in == 100
    assert srv3.replicated_out == 100 and srv3.replicated_in == 100

    print(f"3-Node Klein Ring Replication verified (ports {srv1.port} -> {srv2.port} -> {srv3.port})!")
    srv1.stop()
    srv2.stop()
    srv3.stop()

if __name__ == "__main__":
    main()
