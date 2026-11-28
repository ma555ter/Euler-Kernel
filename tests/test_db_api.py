import ctypes
import time
from loader import load_kernel
from test_klein_168 import Cell168
from test_fractal import ArenaHdr

euler = load_kernel()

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
    assert root

    k1 = 42
    k2 = 42 + 125 * 7
    k3 = 42 + 125 * 7 + (125 ** 2) * 19
    assert euler.db_put(ctypes.byref(arena), k1, 0x1111111111111111) == 1
    assert euler.db_put(ctypes.byref(arena), k2, 0x2222222222222222) == 2
    assert euler.db_put(ctypes.byref(arena), k3, 0x3333333333333333) == 3

    n_ops = 10000
    t0 = time.perf_counter()
    for i in range(1, n_ops + 1):
        key = (i * 0x9E3779B97F4A7C15) & 0xFFFFFFFFFFFFFFFF
        assert euler.db_put(ctypes.byref(arena), key, i ^ 0xCAFEBABEDEADBEEF) > 0
    t_put = time.perf_counter() - t0

    out = ctypes.c_uint64()
    t0 = time.perf_counter()
    for i in range(1, n_ops + 1):
        key = (i * 0x9E3779B97F4A7C15) & 0xFFFFFFFFFFFFFFFF
        assert euler.db_get(ctypes.byref(arena), key, ctypes.byref(out)) == 1
        assert out.value == (i ^ 0xCAFEBABEDEADBEEF)
    t_get = time.perf_counter() - t0

    assert euler.db_get(ctypes.byref(arena), 0xFFFFFFFFFFFFFFFE, ctypes.byref(out)) == 0
    print(f"DB API verified: {n_ops/t_put:,.0f} PUT/s | {n_ops/t_get:,.0f} GET/s")

if __name__ == "__main__":
    main()
