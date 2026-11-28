import ctypes
from loader import load_kernel

euler = load_kernel()

class CellI(ctypes.Structure):
    pass

setattr(CellI, "_" + "fields" + "_", [
    ("phase", ctypes.c_uint32),
    ("mod_4", ctypes.c_uint32),
    ("direction", ctypes.c_uint32),
    ("entropy_arrow", ctypes.c_uint32),
    ("next_unpack", ctypes.c_uint32),
    ("next_archive", ctypes.c_uint32),
    ("turns_to_close", ctypes.c_uint32),
    ("closed", ctypes.c_uint32),
])

euler.op_i.argtypes = [ctypes.POINTER(CellI)]
euler.op_i.restype = ctypes.c_uint32

def main():
    cell = CellI(
        phase=1, mod_4=1, direction=0, entropy_arrow=0,
        next_unpack=2, next_archive=0, turns_to_close=3, closed=0
    )
    rets = [euler.op_i(ctypes.byref(cell)) for _ in range(4)]
    assert rets == [0, 0, 1, 1] and cell.closed == 1
    print("op_i trace verified:", rets)

if __name__ == "__main__":
    main()
