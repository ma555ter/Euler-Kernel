import ctypes
import time
from pathlib import Path
from test_klein_168 import Cell168
from test_fractal import ArenaHdr

lib_path = Path(__file__).resolve().parent.parent / "build" / "libeuler.dylib"
euler = ctypes.CDLL(str(lib_path))

euler.db_arena_init.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_void_p, ctypes.c_uint64]
euler.db_arena_init.restype = ctypes.POINTER(Cell168)

euler.db_put.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_uint64, ctypes.c_uint64]
euler.db_put.restype = ctypes.c_uint32

euler.db_get.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_uint64, ctypes.POINTER(ctypes.c_uint64)]
euler.db_get.restype = ctypes.c_uint32

def main():
    pool_size = 21000 * 500
    pool = ctypes.create_string_buffer(pool_size)
    arena = ArenaHdr()

    root = euler.db_arena_init(ctypes.byref(arena), pool, pool_size)
    assert root, "Failed to init DB arena"

    # 1. Тест намеренной коллизии по модулю 125 (ключи уходят вглубь фрактала!)
    k1 = 42
    k2 = 42 + 125 * 7
    k3 = 42 + 125 * 7 + (125 ** 2) * 19

    d1 = euler.db_put(ctypes.byref(arena), k1, 0x1111111111111111)
    d2 = euler.db_put(ctypes.byref(arena), k2, 0x2222222222222222)
    d3 = euler.db_put(ctypes.byref(arena), k3, 0x3333333333333333)
    print(f"Collision fractal descent depths: k1->lvl {d1}, k2->lvl {d2}, k3->lvl {d3}")
    assert (d1, d2, d3) == (1, 2, 3), f"Expected depths (1, 2, 3), got {(d1, d2, d3)}"

    # 2. Массовая запись и чтение 10 000 ключей с замером скорости
    n_ops = 10000
    t0 = time.perf_counter()
    for i in range(1, n_ops + 1):
        key = (i * 0x9E3779B97F4A7C15) & 0xFFFFFFFFFFFFFFFF
        val = i ^ 0xCAFEBABEDEADBEEF
        lvl = euler.db_put(ctypes.byref(arena), key, val)
        assert lvl > 0, f"OOM at item {i}"
    t_put = time.perf_counter() - t0

    out = ctypes.c_uint64()
    t0 = time.perf_counter()
    for i in range(1, n_ops + 1):
        key = (i * 0x9E3779B97F4A7C15) & 0xFFFFFFFFFFFFFFFF
        expected = i ^ 0xCAFEBABEDEADBEEF
        found = euler.db_get(ctypes.byref(arena), key, ctypes.byref(out))
        assert found == 1 and out.value == expected, f"Mismatch at {i}"
    t_get = time.perf_counter() - t0

    assert euler.db_get(ctypes.byref(arena), 0xFFFFFFFFFFFFFFFE, ctypes.byref(out)) == 0

    print(f"10,000 PUTs: {t_put*1000:.2f} ms ({n_ops/t_put:,.0f} ops/sec)")
    print(f"10,000 GETs: {t_get*1000:.2f} ms ({n_ops/t_get:,.0f} ops/sec)")
    print(f"Active 5x5x5 Klein clusters: {arena.levels} | Arena used: {arena.offset:,} bytes")
    print("EULER-KERNEL FRACTAL DB API VERIFIED!")

if __name__ == "__main__":
    main()
