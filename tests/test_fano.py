import ctypes
from loader import load_kernel
from test_klein_168 import Cell168

euler = load_kernel()

euler.klein_init_cluster.argtypes = [ctypes.POINTER(Cell168)]
euler.fano_mul_octonion.argtypes = [ctypes.POINTER(Cell168), ctypes.POINTER(Cell168), ctypes.POINTER(Cell168)]
euler.fano_klein_interact.argtypes = [ctypes.POINTER(Cell168)]
euler.fano_klein_interact.restype = ctypes.POINTER(Cell168)

def norm_sq(c):
    return sum(getattr(c, f"e{i}") ** 2 for i in range(8))

def main():
    a = Cell168(e0=1, e1=2, e2=-1, e3=3, e4=0, e5=-2, e6=1, e7=4)
    b = Cell168(e0=-2, e1=1, e2=3, e3=-1, e4=2, e5=1, e6=-3, e7=2)
    dst = Cell168()

    euler.fano_mul_octonion(ctypes.byref(dst), ctypes.byref(a), ctypes.byref(b))
    assert norm_sq(dst) == norm_sq(a) * norm_sq(b)

    e1 = Cell168(e1=1)
    e2 = Cell168(e2=1)
    res_pos = Cell168()
    res_neg = Cell168()
    euler.fano_mul_octonion(ctypes.byref(res_pos), ctypes.byref(e1), ctypes.byref(e2))
    euler.fano_mul_octonion(ctypes.byref(res_neg), ctypes.byref(e2), ctypes.byref(e1))
    assert res_pos.e7 == 1 and res_neg.e7 == -1
    print("Fano octonion multiplication verified!")

if __name__ == "__main__":
    main()
