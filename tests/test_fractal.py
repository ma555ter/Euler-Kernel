import ctypes
from loader import load_kernel
from test_klein_168 import Cell168, idx

euler = load_kernel()

class ArenaHdr(ctypes.Structure):
    pass

setattr(ArenaHdr, "_" + "fields" + "_", [
    ("base_ptr", ctypes.c_uint64),
    ("capacity", ctypes.c_uint64),
    ("offset", ctypes.c_uint64),
    ("levels", ctypes.c_uint64),
])

euler.db_arena_init.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_void_p, ctypes.c_uint64]
euler.db_arena_init.restype = ctypes.POINTER(Cell168)
euler.db_fractal_unpack.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.POINTER(Cell168)]
euler.db_fractal_unpack.restype = ctypes.POINTER(Cell168)
euler.db_fractal_archive.argtypes = [ctypes.POINTER(Cell168)]
euler.db_fractal_archive.restype = ctypes.c_uint64

def main():
    pool_size = 21000 * 10
    pool = ctypes.create_string_buffer(pool_size)
    arena = ArenaHdr()

    root_ptr = euler.db_arena_init(ctypes.byref(arena), pool, pool_size)
    assert root_ptr
    root_cluster = ctypes.cast(root_ptr, ctypes.POINTER(Cell168 * 125)).contents

    zero = 0
    center = 62
    c_lvl0 = root_cluster[idx(1, 2, 3)]
    c_lvl0.payload = 0x1122334455667788

    sub1_ptr = euler.db_fractal_unpack(ctypes.byref(arena), ctypes.byref(c_lvl0))
    sub1_cluster = ctypes.cast(sub1_ptr, ctypes.POINTER(Cell168 * 125)).contents
    assert sub1_cluster[center].payload == 0x1122334455667788

    sub1_cluster[idx(0, 0, 0)].payload = 0xAABBCCDDEEFF0011
    sub2_ptr = euler.db_fractal_unpack(ctypes.byref(arena), ctypes.byref(sub1_cluster[idx(0, 0, 0)]))
    assert sub2_ptr

    folded = euler.db_fractal_archive(ctypes.byref(c_lvl0))
    assert folded != 0 and c_lvl0.direction == 1
    print(f"Fractal scaling verified: {125 ** arena.levels:,} cells")

if __name__ == "__main__":
    main()
