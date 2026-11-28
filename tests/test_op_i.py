import ctypes
from pathlib import Path

lib_path = Path(__file__).resolve().parent.parent / "build" / "libeuler.dylib"
euler = ctypes.CDLL(str(lib_path))

class CellI(ctypes.Structure):
    _fields_ = [
        ("phase", ctypes.c_uint32),
        ("mod_4", ctypes.c_uint32),
        ("direction", ctypes.c_uint32),
        ("entropy_arrow", ctypes.c_uint32),
        ("next_unpack", ctypes.c_uint32),
        ("next_archive", ctypes.c_uint32),
        ("turns_to_close", ctypes.c_uint32),
        ("closed", ctypes.c_uint32),
    ]

euler.op_i.argtypes = [ctypes.POINTER(CellI)]
euler.op_i.restype = ctypes.c_uint32

def main():
    cell = CellI(
        phase=1, mod_4=1, direction=0, entropy_arrow=0,
        next_unpack=2, next_archive=0, turns_to_close=3, closed=0
    )

    print(f"Start: phase={cell.phase}, mod_4={cell.mod_4}, dir={cell.direction}, "
          f"entropy={cell.entropy_arrow}, turns={cell.turns_to_close}, closed={cell.closed}")

    for step in range(1, 5):
        ret = euler.op_i(ctypes.byref(cell))
        print(f"Step {step}: ret={ret} | phase={cell.phase}, mod_4={cell.mod_4}, "
              f"dir={cell.direction}, entropy={cell.entropy_arrow}, "
              f"turns={cell.turns_to_close}, closed={cell.closed}")

if __name__ == "__main__":
    main()
