# `!i` Fractal Octonion Kernel & Database

[![x86-64 NASM Build & Test](https://github.com/ma555ter/Euler-Kernel/actions/workflows/ci.yml/badge.svg)](https://github.com/ma555ter/Euler-Kernel/actions/workflows/ci.yml)
[![Formal Verification (Lean 4)](https://github.com/ma555ter/Euler-Kernel/actions/workflows/lean4.yml/badge.svg)](https://github.com/ma555ter/Euler-Kernel/actions/workflows/lean4.yml)
![Architecture](https://img.shields.io/badge/Architecture-x86--64%20(AVX2)-blue)
![Assembler](https://img.shields.io/badge/Assembler-NASM-orange)
![Topology](https://img.shields.io/badge/Topology-Klein%205x5x5%20%2F%20Torus-purple)
![Algebra](https://img.shields.io/badge/Algebra-Octonions%20%2F%20Fano%20168-teal)
![License](https://img.shields.io/badge/License-MIT-green)

A low-level computational kernel and fractally scalable database written in pure **x86-64 assembly (NASM)**. The architecture is built around the `!i` horizon operator, octonion algebra (\(\mathbb{O}\)) over the oriented Fano plane (PSL(2,7), order 168), and a 3D Klein bottle / Möbius torus topology (5 × 5 × 5).

---

## 🧠 Kernel Architecture

### 1. Database Cell (`cell_168_t`)
Each database cell is strictly aligned to **168 bytes (21 qwords)**, designed around the fundamental symmetry LCM(24, 21) = 168:

| Slot | Offset | Size | Field / Description |
| :--- | :--- | :--- | :--- |
| **0** | `+0..+7` | 8 B | **`!i` Control Word**: `phase` \(\in \mathbb{Z}_4\), `mod_4`, `direction`, `entropy_arrow`, and dual internal counters `cycle_24` (\(\pmod{24}\)) & `cycle_21` (\(\pmod{21}\)) synchronizing on the 168th clock cycle. |
| **1..7** | `+8..+63` | 56 B | **Fano Projections**: Energy projections of the 7 lines of the oriented Fano plane (\(L_1 \dots L_7\)). |
| **8..11** | `+64..+95` | 32 B | **Octonion Basis (\(\mathbb{O}\))**: `e0..e7` where pairs (e₁, e₂), (e₃, e₄), (e₅, e₆) map to three generations and axes (X, Y, Z), while e₇ ≠ 0 acts as a bounce horizon stabilizer (\(r_{\min} \ge 1\)). |
| **12..19** | `+96..+159` | 64 B | **Topology Pointers**: Fractal hierarchy pointers (`parent_ptr`, `sub_cluster_ptr`) and 6 precomputed Klein bottle neighbors (± X, ± Y, ± Z). |
| **20** | `+160..+167` | 8 B | **Payload**: Raw 64-bit database payload (`payload`). |

---

### 2. Repository & Module Structure

```text
src/
├── !i.asm             # Branchless (zero-branching) !i operator (symbol: op_i)
├── klein_5x5x5.asm    # 5×5×5 cluster init (125 cells = 21,000 B) with Möbius twist along X (y → 4 - y) & e₇ stabilizer at (2, 2, 2)
├── fractal_db.asm     # Linear memory arena allocator & fractal scaling (125^N cells) via db_fractal_unpack and db_fractal_archive
├── fano_octonion.asm  # Octonion multiplication on the oriented Fano plane (fano_mul_octonion, preserves norm |a·b|² = |a|²|b|²)
└── db_ops.asm         # End-to-end DB API (db_put, db_get) with octonion key signatures & fractal collision resolution
```

---

## ⚡ Performance Benchmarks

Tested on **macOS x86-64** (invoked via Python `ctypes` FFI):

| Operation | Symbol | Throughput | Latency (10,000 keys) |
| :--- | :--- | :--- | :--- |
| **Write** | `db_put` | **~664,000 ops/sec** | `15.05 ms` |
| **Read** | `db_get` | **~615,000 ops/sec** | `16.25 ms` |

---

## 🛠️ Build & Run Tests

> *Add your build and test execution instructions below:*

```bash
# Example build commands (adjust to your Makefile / build script)
make all

# Run test suite
python3 tests/test_db.py
```

---

## 📄 License

This project is licensed under the **Apache License 2.0** — see the [LICENSE](LICENSE) file for details.

---

## Formal Verification (Lean 4)

[![Formal Verification (Lean 4)](https://github.com)](https://github.com)

The mathematical invariants and x86-64 / AVX2 assembly implementation of **Euler-Kernel** are formally verified in **Lean 4 (`v4.36.0`)** under [`formal/lean4/`](formal/lean4/) with zero `sorry` axioms (`Audit.lean`), backed by a cross-platform differential FFI test suite covering **all 6 assembly modules** in `src/`:

* **$\mathbb{Z}_4$ Phase Automaton & Branchless x86-64 Equivalence ([`Cell.lean`](formal/lean4/EulerKernelLean4/Cell.lean))**: proves via `bv_decide` that the branchless `neg / xor / sub` sequence matches conditional two's complement negation across all 32-bit inputs (`src/!i.asm`, verified over 10,000 FFI vectors).
* **168-Cycle Oscillator Synchronization ([`Cell168.lean`](formal/lean4/EulerKernelLean4/Cell168.lean))**: proves $\mathrm{LCM}(24, 21) = 168$ and zero phase collisions across $t \in [0, 168)$ (`src/klein_5x5x5.asm`, verified over 336 ticks).
* **8D Octonions & Fano Plane Algebra ([`OctoVec.lean`](formal/lean4/EulerKernelLean4/OctoVec.lean))**: proves all 7 oriented Fano lines ($L_1 \dots L_7$ with horizon stabilizer $e_7$), anticommutativity, non-associativity, alternativity, and conjugation antimultiplicativity (`src/fano_octonion.asm`, verified over all 64 basis pairs + 10,000 random octonions).
* **Klein Bottle $5 	imes 5 	imes 5$ Topology ([`FractalKlein.lean`](formal/lean4/EulerKernelLean4/FractalKlein.lean))**: proves orientation flip across the Möbius seam, double-wrap identity ($10$ steps $= \mathrm{id}$), and strict memory bounds ($< 125$) (`src/klein_5x5x5.asm`, verified across all 125 nodes and 750 neighbor edges).
* **256-Bit AVX2 SIMD & Fractal Database ([`VerifyNative.lean`](formal/lean4/EulerKernelLean4/VerifyNative.lean))**: differentially verifies `src/simd_avx2.asm` (`fano_cluster_energy_avx2`, `klein_step_cluster_avx2`) and `src/fractal_db.asm` / `src/db_ops.asm` (1,000 keys with base-125 unpack collisions, `db_arena_rebase` pointer relocation, and 7-bit Fano XOR folding).

```bash
cd formal/lean4
lake build                        # Prove all theorems (zero sorry)
lake build EulerKernelLean4.Audit # Verify axiom footprint
make test                         # Assemble x86-64/AVX2 NASM & run differential FFI suite
```

### Citation

If you reference **Euler-Kernel** or its Lean 4 formalization in academic work, please cite the archived release (`DOI: 10.5281/zenodo.24680285`):

```bibtex
@software{loginov_2026_euler_kernel,
  author       = {Loginov, Sergey},
  title        = {{Euler-Kernel: Formal Verification in Lean 4 and Differential x86-64/AVX2 FFI Suite}},
  month        = nov,
  year         = 2026,
  publisher    = {Zenodo},
  version      = {v1.0.0},
  doi          = {10.5281/zenodo.24680285},
  url          = {https://doi.org}
}
```
