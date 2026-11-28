import ctypes
import sys
from pathlib import Path

def _load_lib():
    ext = "dylib" if sys.platform == "darwin" else "so"
    root = Path(__file__).resolve().parent.parent
    lib_path = root / "build" / f"libeuler.{ext}"
    if not lib_path.exists():
        raise FileNotFoundError(f"Native library not found at {lib_path}. Run 'make' first.")
    lib = ctypes.CDLL(str(lib_path))

    lib.db_arena_init.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_void_p, ctypes.c_uint64]
    lib.db_arena_init.restype = ctypes.POINTER(Cell168)

    lib.db_arena_rebase.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_void_p]
    lib.db_arena_rebase.restype = ctypes.c_uint64

    lib.db_put.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_uint64, ctypes.c_uint64]
    lib.db_put.restype = ctypes.c_uint32

    lib.db_get.argtypes = [ctypes.POINTER(ArenaHdr), ctypes.c_uint64, ctypes.POINTER(ctypes.c_uint64)]
    lib.db_get.restype = ctypes.c_uint32
    return lib

class Cell168(ctypes.Structure):
    pass

setattr(Cell168, "_" + "fields" + "_", [
    ("phase", ctypes.c_uint8),
    ("mod_4", ctypes.c_uint8),
    ("direction", ctypes.c_uint8),
    ("entropy_arrow", ctypes.c_uint8),
    ("cycle_24", ctypes.c_uint8),
    ("cycle_21", ctypes.c_uint8),
    ("turns_to_close", ctypes.c_uint8),
    ("closed", ctypes.c_uint8),
    ("fano_lines", ctypes.c_uint64 * 7),
    ("e0", ctypes.c_int32), ("e1", ctypes.c_int32),
    ("e2", ctypes.c_int32), ("e3", ctypes.c_int32),
    ("e4", ctypes.c_int32), ("e5", ctypes.c_int32),
    ("e6", ctypes.c_int32), ("e7", ctypes.c_int32),
    ("parent_ptr", ctypes.c_uint64),
    ("sub_cluster_ptr", ctypes.c_uint64),
    ("neighbors", ctypes.c_uint64 * 6),
    ("payload", ctypes.c_uint64),
])

class ArenaHdr(ctypes.Structure):
    pass

setattr(ArenaHdr, "_" + "fields" + "_", [
    ("base_ptr", ctypes.c_uint64),
    ("capacity", ctypes.c_uint64),
    ("offset", ctypes.c_uint64),
    ("levels", ctypes.c_uint64),
])

class EulerDB:
    """Высокоуровневая обёртка над фрактальной БД Euler-Kernel."""

    def __init__(self, max_clusters: int = 2000):
        self.lib = _load_lib()
        self.pool_size = 21000 * max_clusters
        self._pool = ctypes.create_string_buffer(self.pool_size)
        self.arena = ArenaHdr()
        root = self.lib.db_arena_init(ctypes.byref(self.arena), self._pool, self.pool_size)
        if not root:
            raise MemoryError("Failed to initialize Euler-Kernel arena")

    def put(self, key: int, value: int) -> int:
        depth = self.lib.db_put(ctypes.byref(self.arena), key & 0xFFFFFFFFFFFFFFFF, value & 0xFFFFFFFFFFFFFFFF)
        if depth == 0:
            raise MemoryError("Euler-Kernel arena capacity exceeded")
        return depth

    def get(self, key: int):
        out = ctypes.c_uint64()
        found = self.lib.db_get(ctypes.byref(self.arena), key & 0xFFFFFFFFFFFFFFFF, ctypes.byref(out))
        return out.value if found == 1 else None

    def trace(self, key: int) -> list:
        """Возвращает пошаговую траекторию ключа по уровням бутылки Клейна 5x5x5."""
        key_u64 = key & 0xFFFFFFFFFFFFFFFF
        expected_e0 = ctypes.c_int32(key_u64 & 0xFFFFFFFF).value
        expected_e7 = ctypes.c_int32(((key_u64 & 0xFFFFFFFF) ^ 0x9E3779B9) | 1).value

        cluster_addr = self.arena.base_ptr
        rem = key_u64
        level = 1
        hops = []

        while cluster_addr:
            idx = rem % 125
            rem //= 125
            x = idx % 5
            y = (idx // 5) % 5
            z = idx // 25

            cell_addr = cluster_addr + idx * 168
            cell = Cell168.from_address(cell_addr)

            is_empty = (cell.e0 == 0 and cell.e7 == 0)
            is_match = (cell.e0 == expected_e0 and cell.e7 == expected_e7)

            if is_match:
                status = "MATCH"
            elif is_empty:
                status = "EMPTY"
            else:
                status = "BOUNCE_COLLISION" if cell.sub_cluster_ptr else "COLLISION_LEAF"

            hops.append({
                "level": level,
                "idx": idx,
                "coords": (x, y, z),
                "is_horizon": (x, y, z) == (2, 2, 2),
                "phase": cell.phase,
                "mod_4": cell.mod_4,
                "direction": "archive" if cell.direction else "unpack",
                "entropy": "bwd" if cell.entropy_arrow else "fwd",
                "cycle_24": cell.cycle_24,
                "cycle_21": cell.cycle_21,
                "e0": cell.e0,
                "e7": cell.e7,
                "payload": cell.payload,
                "status": status,
                "sub_cluster_ptr": cell.sub_cluster_ptr,
            })

            if is_match or is_empty or not cell.sub_cluster_ptr:
                break

            cluster_addr = cell.sub_cluster_ptr
            level += 1

        return hops

    def __setitem__(self, key: int, value: int):
        self.put(key, value)

    def __getitem__(self, key: int) -> int:
        val = self.get(key)
        if val is None:
            raise KeyError(key)
        return val

    def __contains__(self, key: int) -> bool:
        return self.get(key) is not None

    @property
    def stats(self) -> dict:
        return {
            "clusters": self.arena.levels,
            "capacity_cells": 125 ** min(self.arena.levels, 8),
            "bytes_used": self.arena.offset,
            "bytes_total": self.arena.capacity,
        }

    def save(self, filepath: str):
        with open(filepath, "wb") as f:
            f.write(bytes(self.arena))
            f.write(self._pool.raw[:self.arena.offset])

    @classmethod
    def load(cls, filepath: str, max_clusters: int = 2000) -> "EulerDB":
        with open(filepath, "rb") as f:
            hdr_bytes = f.read(ctypes.sizeof(ArenaHdr))
            data_bytes = f.read()

        obj = cls.__new__(cls)
        obj.lib = _load_lib()
        obj.arena = ArenaHdr.from_buffer_copy(hdr_bytes)
        obj.pool_size = max(21000 * max_clusters, len(data_bytes))
        obj.arena.capacity = obj.pool_size
        obj._pool = ctypes.create_string_buffer(obj.pool_size)
        ctypes.memmove(obj._pool, data_bytes, len(data_bytes))
        obj.lib.db_arena_rebase_avx2(ctypes.byref(obj.arena), obj._pool)
        return obj
