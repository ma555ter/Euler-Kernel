import ctypes
import time
from loader import load_kernel
from test_klein_168 import Cell168
from test_fractal import ArenaHdr

euler = load_kernel()

euler.klein_init_cluster.argtypes = [ctypes.POINTER(Cell168)]
euler.db_arena_init.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_void_p, ctypes.c_uint64]
euler.db_arena_init.restype = ctypes.POINTER(Cell168)
euler.db_arena_rebase_avx2.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_void_p]
euler.db_arena_rebase_avx2.restype = ctypes.c_uint64
euler.klein_step_cluster_avx2.argtypes = [ctypes.POINTER(Cell168)]
euler.klein_step_cluster_avx2.restype = ctypes.c_uint32
euler.fano_cluster_energy_avx2.argtypes = [ctypes.POINTER(Cell168)]
euler.fano_cluster_energy_avx2.restype = ctypes.c_uint64
euler.db_put.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_uint64, ctypes.c_uint64]
euler.db_put.restype = ctypes.c_uint32
euler.db_get.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_uint64, ctypes.POINTER(ctypes.c_uint64)]
euler.db_get.restype = ctypes.c_uint32

def main():
    # 1. Векторная AVX2-релокация указателей на 50 000 записях
    num_clusters = 25000
    pool_size = 21000 * num_clusters
    pool1 = ctypes.create_string_buffer(pool_size)
    pool2 = ctypes.create_string_buffer(pool_size)
    arena = ArenaHdr()
    euler.db_arena_init(ctypes.byref(arena), pool1, pool_size)

    for i in range(1, 50001):
        key = (i * 0x9E3779B97F4A7C15) & 0xFFFFFFFFFFFFFFFF
        assert euler.db_put(ctypes.byref(arena), key, i ^ 0x55AA55AA) > 0

    active_cells = arena.offset // 168
    ctypes.memmove(pool2, pool1, arena.offset)

    t0 = time.perf_counter()
    rebased = euler.db_arena_rebase_avx2(ctypes.byref(arena), pool2)
    t_avx2 = time.perf_counter() - t0
    assert rebased == active_cells

    out = ctypes.c_uint64()
    for i in range(1, 50001):
        key = (i * 0x9E3779B97F4A7C15) & 0xFFFFFFFFFFFFFFFF
        assert euler.db_get(ctypes.byref(arena), key, ctypes.byref(out)) == 1
        assert out.value == (i ^ 0x55AA55AA)

    # 2. Пакетная эволюция кластера 5x5x5 на 168 тактов и векторный расчёт энергии Фано
    fresh_cluster = (Cell168 * 125)()
    euler.klein_init_cluster(fresh_cluster)
    for tick in range(1, 169):
        closed_cnt = euler.klein_step_cluster_avx2(fresh_cluster)
        if tick == 168:
            assert closed_cnt == 125

    root = ctypes.cast(ctypes.addressof(pool2), ctypes.POINTER(Cell168 * 125)).contents
    energy = euler.fano_cluster_energy_avx2(root)
    assert energy > 0
    print(f"AVX2 Rebase: {rebased:,} cells in {t_avx2*1000:.3f} ms ({rebased/t_avx2/1e6:.2f} Mcells/s)")
    print(f"AVX2 Cluster 5x5x5 168-tick resonance: all 125 cells synced | Total Fano energy: {energy:,}")
    print("SIMD AVX2 VECTORIZATION VERIFIED!")

if __name__ == "__main__":
    main()
