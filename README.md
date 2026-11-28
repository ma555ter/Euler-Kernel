# Euler-Kernel

A low-level computational kernel and fractally scalable database written in pure x86-64 assembly (NASM). The architecture is built around the horizon operator !i, octonion algebra \(\mathbb{O}\) on the oriented Fano plane (PSL(2,7), order 168), and a 3D Klein bottle / Möbius torus topology (5×5×5).

Kernel Architecture


1. Database Cell (168 bytes = 21 qwords)

The cell_168_t structure is designed around the symmetry LCM(24, 21) = 168:
• Slot 0 (+0..+7, 8 bytes): !i control word (phase \(\in \mathbb{Z}_{4}\), mod_4, direction, entropy_arrow, and two internal counters cycle_24 \(\mathinner{\;\left(\mod \,24\right)}\) and cycle_21 \(\mathinner{\;\left(\mod \,21\right)}\) that synchronize on the 168th clock cycle).
• Slots 1..7 (+8..+63, 56 bytes): Energy projections of the 7 lines of the Fano plane (\(L_1 \dots L_7\)).
• Slots 8..11 (+64..+95, 32 bytes): Octonion basis \(\mathbb{O}\) (e0..e7), where pairs (e₁, e₂), (e₃, e₄), (e₅, e₆) correspond to three generations and axes (X, Y, Z), while e₇ ≠ 0 acts as a bounce horizon stabilizer (\(r_{\min} \ge 1\)).
• Slots 12..19 (+96..+159, 64 bytes): Fractal pointers (parent_ptr, sub_cluster_ptr) and 6 precomputed Klein bottle neighbors (± X, ± Y, ± Z).
• Slot 20 (+160..+167, 8 bytes): Database payload (payload).

2. Module Structure

• src/!i.asm — Branchless (zero-branching) !i operator (symbol op_i).
• src/klein_5x5x5.asm — Initialization of a 5×5×5 cluster (125 cells = 21,000 bytes) in a Klein bottle topology with a Möbius twist along the X-axis (y → 4 - y) and a horizon stabilizer e₇ at the center (2, 2, 2).
• src/fractal_db.asm — Linear memory arena allocator and fractal scaling (\(125^{N}\) cells) via db_fractal_unpack and folding via db_fractal_archive.
• src/fano_octonion.asm — Octonion multiplication on the oriented Fano plane (fano_mul_octonion, preserves norm \(\vert{}a \cdot b\vert{}^2 = \vert{}a\vert{}^2 \vert{}b\vert{}^2\)).
• src/db_ops.asm — End-to-end database API (db_put, db_get) with octonion key signatures and fractal collision resolution.

Performance (macOS x86-64, called via Python ctypes)

• Write (db_put): ~664,000 ops/sec (15.05 ms per 10,000 keys)
• Read (db_get): ~615,000 ops/sec (16.25 ms per 10,000 keys)

Build and Run Tests

```bash
make clean && make
PYTHONPATH=tests python3 tests/test_op_i.py
PYTHONPATH=tests python3 tests/test_klein_168.py
PYTHONPATH=tests python3 tests/test_fractal.py
PYTHONPATH=tests python3 tests/test_fano.py
PYTHONPATH=tests python3 tests/test_db_api.py
```
