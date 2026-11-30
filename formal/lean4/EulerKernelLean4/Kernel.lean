import EulerKernelLean4.Cell
import EulerKernelLean4.Cell168
import EulerKernelLean4.OctoVec
import EulerKernelLean4.FractalKlein

namespace EulerKernel

structure KernelState where
  cell      : Cell
  osc       : Cell168
  klein     : KleinCoord
  state_vec : OctoVec
  deriving Repr, DecidableEq

def kernel_init : KernelState := {
  cell      := cell_i
  osc       := cell_168_init
  klein     := klein_origin
  state_vec := e0
}

def apply_klein_orientation (orient : Fin 2) (v : OctoVec) : OctoVec :=
  if orient.val == 0 then v else octo_conj v

def step_kernel (ks : KernelState) : KernelState :=
  let next_cell  := (step_cell ks.cell).1
  let next_osc   := step_168 ks.osc
  let next_klein := step_klein_x ks.klein
  let rotor      := apply_klein_orientation next_klein.orient e1
  let next_vec   := ks.state_vec ⋆ rotor
  { cell      := next_cell
    osc       := next_osc
    klein     := next_klein
    state_vec := next_vec }

def run_kernel : Nat → KernelState → KernelState
  | 0, ks     => ks
  | n + 1, ks => step_kernel (run_kernel n ks)

theorem run_kernel_osc_proj (t : Nat) (ks : KernelState) :
    (run_kernel t ks).osc = run_168 t ks.osc := by
  induction t with
  | zero => rfl
  | succ k ih =>
    simp only [run_kernel, step_kernel, run_168, ih]

theorem run_kernel_klein_proj (t : Nat) (ks : KernelState) :
    (run_kernel t ks).klein = walk_klein_x t ks.klein := by
  induction t with
  | zero => rfl
  | succ k ih =>
    simp only [run_kernel, step_kernel, walk_klein_x, ih]

theorem orientation_operator_involutive (v : OctoVec) :
    apply_klein_orientation ⟨1, by decide⟩ (apply_klein_orientation ⟨1, by decide⟩ v) = v := by
  simp [apply_klein_orientation, octo_conj_involutive]

theorem step_kernel_preserves_invariants (ks : KernelState) :
    ((step_kernel ks).cell.mod_4 < 4 ∨ ks.cell.closed = true) ∧
    (linear_offset (step_kernel ks).klein < 125) := by
  dsimp only [step_kernel]
  exact ⟨mod_4_in_Z4 ks.cell, linear_offset_in_bounds (step_klein_x ks.klein)⟩

theorem kernel_168_oscillator_sync :
    (run_kernel 168 kernel_init).osc = cell_168_init := by
  rw [run_kernel_osc_proj]
  exact synchronizes_at_168

theorem kernel_10_klein_restores_orientation (ks : KernelState) :
    (run_kernel 10 ks).klein = ks.klein := by
  rw [run_kernel_klein_proj]
  exact klein_double_wrap_identity ks.klein

end EulerKernel
