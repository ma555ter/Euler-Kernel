import ctypes
from loader import load_kernel

euler = load_kernel()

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

assert ctypes.sizeof(Cell168) == 168

euler.klein_init_cluster.argtypes = [ctypes.POINTER(Cell168)]
euler.klein_step_168.argtypes = [ctypes.POINTER(Cell168)]
euler.klein_step_168.restype = ctypes.POINTER(Cell168)

def idx(x, y, z):
    return (z * 5 + y) * 5 + x

def main():
    cluster = (Cell168 * 125)()
    euler.klein_init_cluster(cluster)

    zero = 0
    full_cycle = 168

    assert cluster[idx(4, 1, 0)].neighbors[zero] == ctypes.addressof(cluster[idx(0, 3, 0)])
    assert cluster[idx(2, 2, 2)].e7 == 1

    cell = cluster[zero]
    closed_ticks = []
    for tick in range(1, full_cycle + 1):
        euler.klein_step_168(ctypes.byref(cell))
        if cell.closed == 1:
            closed_ticks.append(tick)

    assert closed_ticks == [full_cycle]
    print("Klein 5x5x5 & LCM(24,21)=168 verified!")

if __name__ == "__main__":
    main()
