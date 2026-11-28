import ctypes
import tempfile
from pathlib import Path
from loader import load_kernel
from test_klein_168 import Cell168, idx
from test_fractal import ArenaHdr

euler = load_kernel()

euler.db_arena_init.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_void_p, ctypes.c_uint64]
euler.db_arena_init.restype = ctypes.POINTER(Cell168)
euler.db_arena_rebase.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_void_p]
euler.db_arena_rebase.restype = ctypes.c_uint64
euler.db_put.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_uint64, ctypes.c_uint64]
euler.db_put.restype = ctypes.c_uint32
euler.db_get.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_uint64, ctypes.POINTER(ctypes.c_uint64)]
euler.db_get.restype = ctypes.c_uint32
euler.klein_step_168.argtypes = [ctypes.POINTER(Cell168)]
euler.klein_step_168.restype = ctypes.POINTER(Cell168)

def main():
    # 1. Создаём исходную арену в памяти и записываем 1000 ключей (включая коллизии)
    pool_size = 21000 * 100
    pool1 = ctypes.create_string_buffer(pool_size)
    arena1 = ArenaHdr()
    euler.db_arena_init(ctypes.byref(arena1), pool1, pool_size)

    for i in range(1, 1001):
        key = i * 125 + (i % 17)
        assert euler.db_put(ctypes.byref(arena1), key, i * 0x10001) > 0

    # 2. Сбрасываем активную часть арены (arena1.offset байт) в бинарный файл на диск
    with tempfile.NamedTemporaryFile(delete=True) as tmp:
        tmp.write(bytes(arena1))
        tmp.write(pool1.raw[:arena1.offset])
        tmp.flush()

        # 3. Загружаем образ с диска в СОВЕРШЕННО ДРУГОЙ буфер по новому адресу
        tmp.seek(0)
        hdr_bytes = tmp.read(ctypes.sizeof(ArenaHdr))
        arena2 = ArenaHdr.from_buffer_copy(hdr_bytes)

        pool2 = ctypes.create_string_buffer(pool_size)
        data_bytes = tmp.read(arena2.offset)
        ctypes.memmove(pool2, data_bytes, len(data_bytes))

        old_addr = arena2.base_ptr
        new_addr = ctypes.addressof(pool2)
        assert old_addr != new_addr, "Buffers happened to share address"

        # 4. Мгновенная релокация всех указателей на уровне ассемблера
        rebased_cells = euler.db_arena_rebase(ctypes.byref(arena2), pool2)
        print(f"Rebased {rebased_cells} cells from {hex(old_addr)} -> {hex(new_addr)}")

        # 5. Проверяем, что все 1000 ключей читаются и топология бутылки Клейна жива
        out = ctypes.c_uint64()
        for i in range(1, 1001):
            key = i * 125 + (i % 17)
            assert euler.db_get(ctypes.byref(arena2), key, ctypes.byref(out)) == 1
            assert out.value == i * 0x10001

        root2 = ctypes.cast(new_addr, ctypes.POINTER(Cell168 * 125)).contents
        zero = 0
        nxt = euler.klein_step_168(ctypes.byref(root2[zero])).contents
        assert nxt.turns_to_close in (167, 168)

    print("ZERO-COPY DISK PERSISTENCE & REBASE VERIFIED!")

if __name__ == "__main__":
    main()
