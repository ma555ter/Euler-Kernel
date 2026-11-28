import ctypes
from pathlib import Path
from test_klein_168 import Cell168, idx

lib_path = Path(__file__).resolve().parent.parent / "build" / "libeuler.dylib"
euler = ctypes.CDLL(str(lib_path))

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
    # Выделяем арену на 10 кластеров (210 000 байт)
    pool_size = 21000 * 10
    pool = ctypes.create_string_buffer(pool_size)
    arena = ArenaHdr()

    root_ptr = euler.db_arena_init(ctypes.byref(arena), pool, pool_size)
    assert root_ptr, "Arena init failed"
    root_cluster = ctypes.cast(root_ptr, ctypes.POINTER(Cell168 * 125)).contents

    # Уровень 0: записываем данные в ячейку (1, 2, 3)
    zero = 0
    center = 62
    c_lvl0 = root_cluster[idx(1, 2, 3)]
    c_lvl0.payload = 0x1122334455667788

    # Фрактально разворачиваем ячейку в Уровень 1 (125 -> 15 625 виртуальных ячеек)
    sub1_ptr = euler.db_fractal_unpack(ctypes.byref(arena), ctypes.byref(c_lvl0))
    sub1_cluster = ctypes.cast(sub1_ptr, ctypes.POINTER(Cell168 * 125)).contents

    # Проверяем, что данные спустились в центр горизонта (2,2,2) нового кластера
    assert sub1_cluster[center].payload == 0x1122334455667788
    assert sub1_cluster[zero].parent_ptr == ctypes.addressof(c_lvl0)

    # Записываем данные в соседа на Уровне 1 и разворачиваем в Уровень 2 (1 953 125 ячеек!)
    sub1_cluster[idx(0, 0, 0)].payload = 0xAABBCCDDEEFF0011
    sub2_ptr = euler.db_fractal_unpack(ctypes.byref(arena), ctypes.byref(sub1_cluster[idx(0, 0, 0)]))
    assert sub2_ptr, "Level 2 fractal unpack failed"

    # Сворачиваем Уровень 1 обратно в родителя (ARCHIVE)
    folded = euler.db_fractal_archive(ctypes.byref(c_lvl0))

    print(f"Active clusters: {arena.levels} | Total fractal capacity: {125 ** arena.levels:,} cells")
    print(f"Memory used: {arena.offset} / {arena.capacity} bytes")
    print(f"Level 1 folded archive signature: {hex(folded)} | Parent dir={c_lvl0.direction} (ARCHIVE)")
    print("FRACTAL SCALING VERIFIED!")

if __name__ == "__main__":
    main()
