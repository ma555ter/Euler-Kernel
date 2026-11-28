import ctypes
from pathlib import Path
from test_klein_168 import Cell168, idx

lib_path = Path(__file__).resolve().parent.parent / "build" / "libeuler.dylib"
euler = ctypes.CDLL(str(lib_path))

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

    # 1. Проверяем мультипликативность нормы октонионов: |a * b|^2 == |a|^2 * |b|^2
    na, nb, nd = norm_sq(a), norm_sq(b), norm_sq(dst)
    assert nd == na * nb, f"Norm violation: {nd} != {na} * {nb}"
    print(f"Octonion norm identity |a*b|^2 == |a|^2 * |b|^2: {nd} == {na} * {nb} (OK)")

    # 2. Проверяем таблицу умножения Фано: e1 * e2 == +e7 и e2 * e1 == -e7
    e1 = Cell168(e1=1)
    e2 = Cell168(e2=1)
    res_pos = Cell168()
    res_neg = Cell168()
    euler.fano_mul_octonion(ctypes.byref(res_pos), ctypes.byref(e1), ctypes.byref(e2))
    euler.fano_mul_octonion(ctypes.byref(res_neg), ctypes.byref(e2), ctypes.byref(e1))
    assert res_pos.e7 == 1 and res_neg.e7 == -1
    print("Fano L1 (1,2,7) anti-commutativity e1*e2 = +e7, e2*e1 = -e7: OK")

    # 3. Проверяем взаимодействие ячеек в кластере 5x5x5
    cluster = (Cell168 * 125)()
    euler.klein_init_cluster(cluster)
    zero = 0
    cluster[zero].e1 = 1
    nxt = euler.fano_klein_interact(ctypes.byref(cluster[zero])).contents
    nxt.e2 = 1
    euler.fano_klein_interact(ctypes.byref(cluster[zero]))

    lines = [cluster[zero].fano_lines[i] for i in range(7)]
    print(f"Fano 7-line energy projections (slots 1..7): {lines}")
    print("FANO MULTIPLICATION VERIFIED!")

if __name__ == "__main__":
    main()
