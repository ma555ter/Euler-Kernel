import tempfile
from euler_kernel import EulerDB, EulerServer, EulerClient

def main():
    db = EulerDB(max_clusters=200)
    db[1001] = 0xAAAAAAAAAAAAAAAA
    db[1001 + 125] = 0xBBBBBBBBBBBBBBBB
    assert 1001 in db and db[1001] == 0xAAAAAAAAAAAAAAAA
    assert db[1001 + 125] == 0xBBBBBBBBBBBBBBBB

    with tempfile.NamedTemporaryFile(delete=True) as tmp:
        db.save(tmp.name)
        db_restored = EulerDB.load(tmp.name)
        assert db_restored[1001] == 0xAAAAAAAAAAAAAAAA
        assert db_restored[1001 + 125] == 0xBBBBBBBBBBBBBBBB

    server = EulerServer(db_restored, host="127.0.0.1", port=0)
    server.start(background=True)

    with EulerClient("127.0.0.1", server.port) as client:
        for i in range(1, 501):
            assert client.put(i * 777, i ^ 0x123456789ABCDEF0) >= 1
        for i in range(1, 501):
            assert client.get(i * 777) == (i ^ 0x123456789ABCDEF0)
        assert client.get(999999999) is None
        st = client.stats()
        print(f"TCP Server verified on port {server.port} | Stats: {st}")

    server.stop()
    print("PYTHON PACKAGE & BINARY TCP SERVER VERIFIED!")

if __name__ == "__main__":
    main()
