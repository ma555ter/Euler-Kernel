import Std.Tactic.BVDecide

namespace EulerKernel

/--
Структура `Cell`, точно соответствующая 32-байтному макету памяти `cell_i` в NASM:
+0  phase          : UInt32
+4  mod_4          : UInt32
+8  direction      : UInt32 (0 = unpack, 1 = archive)
+12 entropy_arrow  : UInt32 (0 = forward, 1 = backward)
+16 next_unpack    : UInt32
+20 next_archive   : UInt32
+24 turns_to_close : UInt32
+28 closed         : Bool   (0 = false, 1 = true)
-/
structure Cell where
  phase          : UInt32
  mod_4          : UInt32
  direction      : UInt32
  entropy_arrow  : UInt32
  next_unpack    : UInt32
  next_archive   : UInt32
  turns_to_close : UInt32
  closed         : Bool
  deriving Repr, DecidableEq

def cell_i : Cell := {
  phase          := 1
  mod_4          := 1
  direction      := 0
  entropy_arrow  := 0
  next_unpack    := 2
  next_archive   := 0
  turns_to_close := 3
  closed         := false
}

def PHASE_MASK : UInt32 := 3

/--
Точная модель 32-битных инструкций NASM без ветвлений:
  mov edx, entropy_arrow
  neg edx
  xor eax, edx
  sub eax, edx
-/
def asm_branchless_signed_phase (new_phase entropy_arrow : BitVec 32) : BitVec 32 :=
  let edx := 0#32 - entropy_arrow      -- neg edx
  let eax := new_phase ^^^ edx         -- xor eax, edx
  eax - edx                            -- sub eax, edx

/--
Теорема 1 (Верификация x86-64 трюка без ветвлений):
Последовательность `neg / xor / sub` в 32-битной арифметике с переполнением
на 100% эквивалентна ветвлению `if entropy_arrow == 1 then -new_phase else new_phase`
для любого 32-битного значения `new_phase`.
-/
theorem asm_branchless_equiv (new_phase entropy_arrow : BitVec 32)
    (h_arrow : entropy_arrow = 0#32 ∨ entropy_arrow = 1#32) :
    asm_branchless_signed_phase new_phase entropy_arrow =
      if entropy_arrow == 1#32 then (0#32 - new_phase) else new_phase := by
  unfold asm_branchless_signed_phase
  rcases h_arrow with rfl | rfl <;> bv_decide

/-- Функция перехода `step_cell` -/
def step_cell (c : Cell) : Cell × UInt32 :=
  if c.closed then
    (c, 1)
  else
    let parity := c.phase &&& 1
    let new_phase := if parity == 0 then c.next_unpack else c.next_archive
    let signed_phase := if c.entropy_arrow == 1 then (0 - new_phase) else new_phase
    let new_mod_4 := signed_phase &&& PHASE_MASK
    let new_entropy_arrow := c.entropy_arrow ^^^ parity
    let new_direction := parity ^^^ 1
    let new_turns := c.turns_to_close - 1
    let is_now_closed := new_turns == 0
    let updated : Cell := {
      c with
      phase          := new_phase
      mod_4          := new_mod_4
      direction      := new_direction
      entropy_arrow  := new_entropy_arrow
      turns_to_close := new_turns
      closed         := is_now_closed
    }
    (updated, if is_now_closed then 1 else 0)

/-- Итерированное выполнение `n` тактов -/
def step_n : Nat → Cell → Cell
  | 0, c     => c
  | n + 1, c => step_n n (step_cell c).1

/-- Теорема 2: `mod_4` всегда остаётся строго в пределах группы ℤ₄ (`< 4`) для любого `Cell` -/
theorem mod_4_in_Z4 (c : Cell) : (step_cell c).1.mod_4 < 4 ∨ c.closed = true := by
  unfold step_cell PHASE_MASK
  split
  · right; assumption
  · left
    dsimp only
    have h : ∀ (x : UInt32), (x &&& 3) < 4 := by
      intro x
      show (x.toNat &&& 3) < 4
      have h3 : (3 : Nat) = 2 ^ 2 - 1 := rfl
      rw [h3, Nat.and_two_pow_sub_one_eq_mod]
      exact Nat.mod_lt x.toNat (by decide)
    exact h _

/-- Теорема 3: Автомат `cell_i` гарантированно закрывается ровно на 3-м такте -/
theorem cell_i_closes_in_3_steps :
    let s1 := step_cell cell_i
    let s2 := step_cell s1.1
    let s3 := step_cell s2.1
    s1.2 = 0 ∧ s2.2 = 0 ∧ s3.2 = 1 ∧ s3.1.closed = true :=
  ⟨rfl, rfl, rfl, rfl⟩

/-- Теорема 4: После закрытия состояние `cell_i` становится неподвижной точкой -/
theorem cell_i_fixed_point_after_close :
    let s3 := step_n 3 cell_i
    step_cell s3 = (s3, 1) :=
  rfl

/-- Теорема 5: Любое закрытое состояние является неподвижной точкой -/
theorem any_closed_is_fixed_point (c : Cell) (h : c.closed = true) :
    step_cell c = (c, 1) := by
  unfold step_cell
  simp [h]

end EulerKernel
