# Euler-Kernel Formal Verification (Lean 4)

Formal verification of the mathematical and machine-level core of **Euler-Kernel** in the **Lean 4 (`v4.36.0`)** interactive theorem prover, paired with a cross-platform differential FFI test suite (`macho64` on macOS and `elf64` on Linux) covering **all 6 x86-64 / AVX2 assembly modules** in `src/*.asm`.

## Formal Specification Architecture (Zero `sorryAx`)

All theorems are mechanically checked by the Lean 4 kernel without `sorry` (verified by [`EulerKernelLean4/Audit.lean`](EulerKernelLean4/Audit.lean)).

| Lean 4 Module | Target NASM Assembly | Proven Theorems & Invariants |
| :--- | :--- | :--- |
| **`EulerKernelLean4/Cell.lean`** | `src/!i.asm` (`op_i` / `step_cell`) | `asm_branchless_equiv` (`bv_decide`: bit-exact equivalence of branchless `neg/xor/sub` to conditional two's complement negation over `BitVec 32`), `mod_4_in_Z4`, `cell_i_closes_in_3_steps`, `any_closed_is_fixed_point` |
| **`EulerKernelLean4/Cell168.lean`** | `include/cell_168.inc`, `src/klein_5x5x5.asm` | `lcm_24_21_eq_168`, `run_168_closed_form`, `synchronizes_at_168`, `no_phase_collisions_before_168` (collision-free phase trajectory on $[0, 168)$), `minimal_period_168` |
| **`EulerKernelLean4/OctoVec.lean`** | `src/fano_octonion.asm` (`fano_mul_octonion`) | `fano_lines_valid` ($L_1 \dots L_7$ with horizon stabilizer $e_7$), `fano_basis_anticommutative`, `octo_not_associative`, `fano_basis_alternative`, `octo_conj_antimultiplicative` |
| **`EulerKernelLean4/FractalKlein.lean`** | `src/klein_5x5x5.asm` (`klein_init_cluster`) | `linear_offset_in_bounds` ($< 125$), `linear_offset_injective`, `klein_single_wrap_flips_orientation` ($y \mapsto 4 - y$), `klein_double_wrap_identity` ($10$ steps $= \mathrm{id}$) |
| **`EulerKernelLean4/Kernel.lean`** | Unified `KernelState` model | `orientation_operator_involutive`, `step_kernel_preserves_invariants`, `kernel_168_oscillator_sync`, `kernel_10_klein_restores_orientation` |
| **`EulerKernelLean4/VerifyNative.lean`** | All 6 modules in `src/*.asm` | 5-stage differential FFI test harness (`!i`, `fano_octonion`, `klein_5x5x5`, `simd_avx2`, `fractal_db` + `db_ops`) |

## Differential FFI Verification Stages (`make test`)

1. **`src/!i.asm` (`step_cell`)**: step-by-step trace of `cell_i` + **10,000** random and boundary 32-bit states.
2. **`src/fano_octonion.asm` (`fano_mul_octonion`)**: all **64 basis pairs** $e_i \star e_j$ + **10,000** random 8D octonions.
3. **`src/klein_5x5x5.asm` (`klein_init_cluster`, `klein_step_168`)**: all **125 nodes (750 neighbor edges)**, Möbius seam wrap (5 steps), double-wrap identity (10 steps), and **336 ticks** ($2 \times 168$ cycles).
4. **`src/simd_avx2.asm` (`fano_cluster_energy_avx2`, `klein_step_cluster_avx2`)**: 256-bit YMM horizontal norm-square reduction and synchronous 125-cell closure at tick 168.
5. **`src/fractal_db.asm` & `src/db_ops.asm`**: insertion and lookup of **1,000 keys** (including multi-level $\bmod 125$ collisions and `db_fractal_unpack`), full memory relocation via `db_arena_rebase`, and 7-bit Fano XOR folding via `db_fractal_archive`.

## Local & CI Execution

```bash
cd formal/lean4
lake build                        # Prove all mathematical theorems
lake build EulerKernelLean4.Audit # Run axiom audit (verify zero sorryAx)
make test                         # Assemble x86-64/AVX2 NASM & run differential FFI suite
```
