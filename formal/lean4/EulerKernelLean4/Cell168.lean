namespace EulerKernel

/--
Двойной фазовый осциллятор `cell_168_t` (синхронизация циклов 24 и 21).
- `cycle_24`: фаза суточного / октаэдрального цикла (0..23)
- `cycle_21`: фаза семеричного / Фано-цикла (0..20)
-/
structure Cell168 where
  cycle_24 : Fin 24
  cycle_21 : Fin 21
  deriving Repr, DecidableEq

/-- Начальное синхронизированное состояние (0, 0) -/
def cell_168_init : Cell168 := {
  cycle_24 := ⟨0, by decide⟩
  cycle_21 := ⟨0, by decide⟩
}

/-- Один такт эволюции осциллятора `cell_168_t` (сброс при достижении порога) -/
def step_168 (c : Cell168) : Cell168 :=
  let next_24 := if h : c.cycle_24.val + 1 < 24 then ⟨c.cycle_24.val + 1, h⟩ else ⟨0, by decide⟩
  let next_21 := if h : c.cycle_21.val + 1 < 21 then ⟨c.cycle_21.val + 1, h⟩ else ⟨0, by decide⟩
  { cycle_24 := next_24, cycle_21 := next_21 }

/-- Эквивалентная арифметическая форма шага без ветвлений (mod 24, mod 21) -/
def step_168_mod (c : Cell168) : Cell168 := {
  cycle_24 := ⟨(c.cycle_24.val + 1) % 24, Nat.mod_lt _ (by decide)⟩
  cycle_21 := ⟨(c.cycle_21.val + 1) % 21, Nat.mod_lt _ (by decide)⟩
}

/-- Теорема 1: Ветвящийся сброс счётчиков полностью эквивалентен модульной арифметике -/
theorem step_168_eq_mod (c : Cell168) : step_168 c = step_168_mod c := by
  unfold step_168 step_168_mod
  cases c with
  | mk c24 c21 =>
    rcases c24 with ⟨v24, h24⟩
    rcases c21 with ⟨v21, h21⟩
    simp only [Cell168.mk.injEq]
    constructor
    · apply Fin.ext; split <;> simp <;> omega
    · apply Fin.ext; split <;> simp <;> omega

/-- Итерированный запуск осциллятора на `t` тактов -/
def run_168 : Nat → Cell168 → Cell168
  | 0, c     => c
  | t + 1, c => step_168 (run_168 t c)

/-- Теорема 2: Замкнутая форма состояния после `t` тактов равна `(t mod 24, t mod 21)` -/
theorem run_168_closed_form (t : Nat) :
    run_168 t cell_168_init =
      { cycle_24 := ⟨t % 24, Nat.mod_lt _ (by decide)⟩
        cycle_21 := ⟨t % 21, Nat.mod_lt _ (by decide)⟩ } := by
  induction t with
  | zero => rfl
  | succ k ih =>
    simp only [run_168, ih, step_168_eq_mod, step_168_mod, Cell168.mk.injEq, Fin.mk.injEq]
    constructor <;> omega

/-- Теорема 3: Наименьшее общее кратное периодов 24 и 21 равно 168 -/
theorem lcm_24_21_eq_168 : Nat.lcm 24 21 = 168 := by
  decide

/-- Теорема 4: На 168-м такте осциллятор возвращается в глобальную точку синхронизации (0, 0) -/
theorem synchronizes_at_168 : run_168 168 cell_168_init = cell_168_init := by
  rw [run_168_closed_form]
  rfl

/--
Теорема 5 (Отсутствие коллизий фаз на всём 168-тактном цикле):
Для любых двух различных тактов `t₁, t₂ < 168` пары фаз `(t₁ mod 24, t₁ mod 21)`
и `(t₂ mod 24, t₂ mod 21)` строго различны.
-/
theorem no_phase_collisions_before_168 (t₁ t₂ : Nat)
    (h1 : t₁ < 168) (h2 : t₂ < 168)
    (h_eq : run_168 t₁ cell_168_init = run_168 t₂ cell_168_init) :
    t₁ = t₂ := by
  rw [run_168_closed_form, run_168_closed_form] at h_eq
  simp only [Cell168.mk.injEq, Fin.mk.injEq] at h_eq
  rcases h_eq with ⟨h24, h21⟩
  omega

/-- Теорема 6: 168 является строго минимальным положительным периодом возврата в (0, 0) -/
theorem minimal_period_168 (t : Nat) (ht_pos : 0 < t) (ht_lt : t < 168) :
    run_168 t cell_168_init ≠ cell_168_init := by
  intro h_eq
  have h_zero : t = 0 := no_phase_collisions_before_168 t 0 ht_lt (by decide) h_eq
  omega

end EulerKernel
