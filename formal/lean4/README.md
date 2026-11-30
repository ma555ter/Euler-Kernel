# Euler-Kernel-Lean4

Формальная верификация математического и машинного ядра **Euler-Kernel** в системе интерактивного доказательства теорем **Lean 4 (v4.36.0)** с дифференциальным FFI-тестированием скомпилированного x86-64 NASM-кода на macOS.

## Архитектура формальной спецификации

Все доказательства проверены ядром Lean 4 без использования `sorry` (подтверждается модулем `EulerKernelLean4/Audit.lean`).

| Модуль | Математический слой | Ключевые доказанные теоремы |
| :--- | :--- | :--- |
| **`EulerKernelLean4/Cell.lean`** | Конечный автомат фаз в группе $\mathbb{Z}_4$ и x86-64 арифметика | `asm_branchless_equiv` (`bv_decide`: эквивалентность `neg/xor/sub` условному знаку), `mod_4_in_Z4`, `cell_i_closes_in_3_steps`, `any_closed_is_fixed_point` |
| **`EulerKernelLean4/Cell168.lean`** | Двойной фазовый осциллятор $\mathbb{Z}_{24} \times \mathbb{Z}_{21}$ | `lcm_24_21_eq_168`, `run_168_closed_form`, `synchronizes_at_168`, `no_phase_collisions_before_168`, `minimal_period_168` |
| **`EulerKernelLean4/OctoVec.lean`** | 8D-октонионы $\mathbb{O}$ и плоскость Фано | `fano_lines_valid` (7 ориентированных прямых), `fano_basis_anticommutative`, `octo_not_associative`, `fano_basis_alternative`, `octo_conj_antimultiplicative` |
| **`EulerKernelLean4/FractalKlein.lean`** | Неориентируемая решётка бутылки Клейна $5 \times 5 \times 5$ | `linear_offset_in_bounds` ($< 125$), `linear_offset_injective`, `klein_single_wrap_flips_orientation`, `klein_double_wrap_identity` ($10$ шагов = $\mathrm{id}$) |
| **`EulerKernelLean4/Kernel.lean`** | Единое синхронизированное состояние `KernelState` | `orientation_operator_involutive`, `step_kernel_preserves_invariants`, `kernel_168_oscillator_sync`, `kernel_10_klein_restores_orientation` |
| **`EulerKernelLean4/VerifyNative.lean`** | Сквозная FFI-верификация x86-64 NASM (`macho64`) | Побитовая сверка `_step_cell` с `EulerKernel.step_cell` на траектории `cell_i` и 10 000 случайных/граничных 32-битных векторах |

## Сборка и запуск

### 1. Проверка всех формальных теорем
```bash
lake build
```

### 2. Аудит аксиом (проверка отсутствия `sorryAx`)
```bash
lake env lean EulerKernelLean4/Audit.lean
```

### 3. Сборка x86-64 NASM и дифференциальный тест (macOS Intel)
```bash
make test
```
