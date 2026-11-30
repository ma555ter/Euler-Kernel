import EulerKernelLean4.Kernel

/-!
# Аудит аксиом Euler-Kernel (Lean 4)
Проверка ядром Lean 4 того, что все ключевые теоремы опираются исключительно
на стандартные конструктивные/классические аксиомы (`propext`, `Classical.choice`, `Quot.sound`, `Lean.ofReduceBool`)
и не содержат `sorryAx`.
-/

#print axioms EulerKernel.asm_branchless_equiv
#print axioms EulerKernel.mod_4_in_Z4
#print axioms EulerKernel.cell_i_closes_in_3_steps
#print axioms EulerKernel.no_phase_collisions_before_168
#print axioms EulerKernel.minimal_period_168
#print axioms EulerKernel.fano_basis_anticommutative
#print axioms EulerKernel.fano_basis_alternative
#print axioms EulerKernel.octo_conj_antimultiplicative
#print axioms EulerKernel.linear_offset_in_bounds
#print axioms EulerKernel.klein_double_wrap_identity
#print axioms EulerKernel.step_kernel_preserves_invariants
#print axioms EulerKernel.kernel_168_oscillator_sync
