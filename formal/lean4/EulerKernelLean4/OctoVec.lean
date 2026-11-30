namespace EulerKernel

/--
8-мерный вектор октониона `OctoVec` (соответствует слотам `+64..+95` в `cell_168_t`):
`e0` — скалярная (действительная) компонента,
`e1..e6` — 3 поколения базиса (оси X, Y, Z),
`e7` — стабилизатор горизонта.
-/
structure OctoVec where
  e0 : Int
  e1 : Int
  e2 : Int
  e3 : Int
  e4 : Int
  e5 : Int
  e6 : Int
  e7 : Int
  deriving Repr, DecidableEq

/-- Базисные орты e₀..e₇ -/
def e0 : OctoVec := ⟨1, 0, 0, 0, 0, 0, 0, 0⟩
def e1 : OctoVec := ⟨0, 1, 0, 0, 0, 0, 0, 0⟩
def e2 : OctoVec := ⟨0, 0, 1, 0, 0, 0, 0, 0⟩
def e3 : OctoVec := ⟨0, 0, 0, 1, 0, 0, 0, 0⟩
def e4 : OctoVec := ⟨0, 0, 0, 0, 1, 0, 0, 0⟩
def e5 : OctoVec := ⟨0, 0, 0, 0, 0, 1, 0, 0⟩
def e6 : OctoVec := ⟨0, 0, 0, 0, 0, 0, 1, 0⟩
def e7 : OctoVec := ⟨0, 0, 0, 0, 0, 0, 0, 1⟩

/-- Унарное отрицание `-x` -/
def octo_neg (x : OctoVec) : OctoVec :=
  ⟨-x.e0, -x.e1, -x.e2, -x.e3, -x.e4, -x.e5, -x.e6, -x.e7⟩

instance : Neg OctoVec := ⟨octo_neg⟩

/--
Точная формула умножения `fano_mul_octonion` из `src/fano_octonion.asm`.
Ориентированные линии Фано со стабилизатором горизонта `e7`:
  L1=(1,2,7), L2=(3,4,7), L3=(5,6,7),
  L4=(1,4,5), L5=(1,3,6), L6=(2,6,4), L7=(2,3,5).
-/
def octo_mul_fano (a b : OctoVec) : OctoVec := {
  e0 := a.e0*b.e0 - a.e1*b.e1 - a.e2*b.e2 - a.e3*b.e3 - a.e4*b.e4 - a.e5*b.e5 - a.e6*b.e6 - a.e7*b.e7
  e1 := a.e0*b.e1 + a.e1*b.e0 + a.e2*b.e7 - a.e7*b.e2 + a.e4*b.e5 - a.e5*b.e4 + a.e3*b.e6 - a.e6*b.e3
  e2 := a.e0*b.e2 + a.e2*b.e0 + a.e7*b.e1 - a.e1*b.e7 + a.e6*b.e4 - a.e4*b.e6 + a.e3*b.e5 - a.e5*b.e3
  e3 := a.e0*b.e3 + a.e3*b.e0 + a.e4*b.e7 - a.e7*b.e4 + a.e6*b.e1 - a.e1*b.e6 + a.e5*b.e2 - a.e2*b.e5
  e4 := a.e0*b.e4 + a.e4*b.e0 + a.e7*b.e3 - a.e3*b.e7 + a.e5*b.e1 - a.e1*b.e5 + a.e2*b.e6 - a.e6*b.e2
  e5 := a.e0*b.e5 + a.e5*b.e0 + a.e6*b.e7 - a.e7*b.e6 + a.e1*b.e4 - a.e4*b.e1 + a.e2*b.e3 - a.e3*b.e2
  e6 := a.e0*b.e6 + a.e6*b.e0 + a.e7*b.e5 - a.e5*b.e7 + a.e1*b.e3 - a.e3*b.e1 + a.e4*b.e2 - a.e2*b.e4
  e7 := a.e0*b.e7 + a.e7*b.e0 + a.e1*b.e2 - a.e2*b.e1 + a.e3*b.e4 - a.e4*b.e3 + a.e5*b.e6 - a.e6*b.e5
}

infixl:70 " ⋆ " => octo_mul_fano

/-- Сопряжение октониона `conj(x)` -/
def octo_conj (x : OctoVec) : OctoVec :=
  ⟨x.e0, -x.e1, -x.e2, -x.e3, -x.e4, -x.e5, -x.e6, -x.e7⟩

/-- Квадрат евклидовой нормы `N(x) = ∑ xᵢ²` -/
def norm_sq (x : OctoVec) : Int :=
  x.e0*x.e0 + x.e1*x.e1 + x.e2*x.e2 + x.e3*x.e3 + x.e4*x.e4 + x.e5*x.e5 + x.e6*x.e6 + x.e7*x.e7

/-- Список всех 7 мнимых базисных единиц -/
def imag_basis : List OctoVec := [e1, e2, e3, e4, e5, e6, e7]

/-- Теорема 1: `e0` является двусторонней мультипликативной единицей -/
theorem e0_mul (x : OctoVec) : e0 ⋆ x = x := by
  cases x; simp [e0, octo_mul_fano]

theorem mul_e0 (x : OctoVec) : x ⋆ e0 = x := by
  cases x; simp [e0, octo_mul_fano]

/-- Теорема 2: Инволютивность сопряжения `conj(conj(x)) = x` -/
theorem octo_conj_involutive (x : OctoVec) : octo_conj (octo_conj x) = x := by
  cases x; simp [octo_conj]

/-- Теорема 3: Квадрат каждой из 7 мнимых единиц Фано равен `-e0` -/
theorem imag_units_square_neg_one :
    (e1 ⋆ e1 = -e0) ∧ (e2 ⋆ e2 = -e0) ∧ (e3 ⋆ e3 = -e0) ∧
    (e4 ⋆ e4 = -e0) ∧ (e5 ⋆ e5 = -e0) ∧ (e6 ⋆ e6 = -e0) ∧ (e7 ⋆ e7 = -e0) :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

/-- Теорема 4: Все 7 ориентированных линий Фано из `src/fano_octonion.asm` выполняются точно -/
theorem fano_lines_valid :
    (e1 ⋆ e2 = e7) ∧ (e3 ⋆ e4 = e7) ∧ (e5 ⋆ e6 = e7) ∧
    (e1 ⋆ e4 = e5) ∧ (e1 ⋆ e3 = e6) ∧ (e2 ⋆ e6 = e4) ∧ (e2 ⋆ e3 = e5) :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

/-- Теорема 5: Полная антикоммутативность всех пар различных мнимых единиц `eᵢ ⋆ eⱼ = -(eⱼ ⋆ eᵢ)` -/
theorem fano_basis_anticommutative :
    imag_basis.all (fun a => imag_basis.all (fun b => a == b || (a ⋆ b == -(b ⋆ a)))) = true :=
  rfl

/-- Теорема 6: Неассоциативность октонионов — `(e1 ⋆ e4) ⋆ e3 ≠ e1 ⋆ (e4 ⋆ e3)` -/
theorem octo_not_associative : (e1 ⋆ e4) ⋆ e3 ≠ e1 ⋆ (e4 ⋆ e3) := by
  intro h; cases h

/-- Теорема 7: Левая и правая альтернативность на всём мнимом базисе Фано -/
theorem fano_basis_alternative :
    imag_basis.all (fun a => imag_basis.all (fun b =>
      ((a ⋆ a) ⋆ b == a ⋆ (a ⋆ b)) && ((b ⋆ a) ⋆ a == b ⋆ (a ⋆ a)))) = true :=
  rfl

/-- Теорема 8: Закон сопряжения произведения `conj(x ⋆ y) = conj(y) ⋆ conj(x)` для любых `x, y` -/
theorem octo_conj_antimultiplicative (x y : OctoVec) :
    octo_conj (x ⋆ y) = octo_conj y ⋆ octo_conj x := by
  cases x; cases y
  simp only [octo_conj, octo_mul_fano, OctoVec.mk.injEq]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> grind

end EulerKernel
