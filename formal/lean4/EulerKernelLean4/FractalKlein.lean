namespace EulerKernel

/--
Узел 5×5×5 решётки бутылки Клейна (соответствует `klein_5x5x5.asm` и `fk_route_fractal32`):
- `x`      : координата вдоль оси склейки Мёбиуса (0..4)
- `y`      : поперечная периодическая координата (0..4)
- `z`      : фрактальный слой глубины (0..4)
- `orient` : локальный бит ориентации поверхности (0 = прямая, 1 = инвертированная)
-/
structure KleinCoord where
  x      : Fin 5
  y      : Fin 5
  z      : Fin 5
  orient : Fin 2
  deriving Repr, DecidableEq

/-- Начальный узел (0, 0, 0) с прямой ориентацией -/
def klein_origin : KleinCoord := {
  x      := ⟨0, by decide⟩
  y      := ⟨0, by decide⟩
  z      := ⟨0, by decide⟩
  orient := ⟨0, by decide⟩
}

/--
Шаг вдоль периодической оси `y`:
`(x, y, z, o) ↦ (x, (y + 1) mod 5, z, o)`.
-/
def step_klein_y (k : KleinCoord) : KleinCoord := {
  k with
  y := ⟨(k.y.val + 1) % 5, Nat.mod_lt _ (by decide)⟩
}

/--
Шаг вдоль неориентируемой оси `x` (топологическая склейка бутылки Клейна):
- если `x < 4`: `(x + 1, y, z, o)`
- если `x = 4` (переход через шов): `(0, 4 - y, z, o ⊕ 1)`
-/
def step_klein_x (k : KleinCoord) : KleinCoord :=
  if h : k.x.val + 1 < 5 then
    { k with x := ⟨k.x.val + 1, h⟩ }
  else
    { x      := ⟨0, by decide⟩
      y      := ⟨4 - k.y.val, by omega⟩
      z      := k.z
      orient := ⟨1 - k.orient.val, by omega⟩ }

/-- Итерированный обход вдоль оси `x` на `n` шагов -/
def walk_klein_x : Nat → KleinCoord → KleinCoord
  | 0, k     => k
  | n + 1, k => step_klein_x (walk_klein_x n k)

/-- Линейный индекс ячейки в 125-узловом массиве памяти (`x*25 + y*5 + z`) -/
def linear_offset (k : KleinCoord) : Nat :=
  k.x.val * 25 + k.y.val * 5 + k.z.val

/-- Теорема 1: Линейный адрес любого узла строго меньше 125 (гарантия отсутствия Out-Of-Bounds) -/
theorem linear_offset_in_bounds (k : KleinCoord) : linear_offset k < 125 := by
  unfold linear_offset
  have hx := k.x.isLt
  have hy := k.y.isLt
  have hz := k.z.isLt
  omega

/-- Теорема 2: Инъективность линейной адресации (отсутствие коллизий в буфере 5×5×5) -/
theorem linear_offset_injective (a b : KleinCoord)
    (h_off : linear_offset a = linear_offset b) :
    a.x = b.x ∧ a.y = b.y ∧ a.z = b.z := by
  unfold linear_offset at h_off
  have hxa := a.x.isLt; have hya := a.y.isLt; have hza := a.z.isLt
  have hxb := b.x.isLt; have hyb := b.y.isLt; have hzb := b.z.isLt
  refine ⟨Fin.ext ?_, Fin.ext ?_, Fin.ext ?_⟩ <;> omega

/-- Теорема 3: Полный 5-шаговый обход вдоль оси `x` переворачивает ориентацию и отражает `y ↦ 4 - y` -/
theorem klein_single_wrap_flips_orientation (k : KleinCoord) :
    walk_klein_x 5 k =
      { x      := k.x
        y      := ⟨4 - k.y.val, by omega⟩
        z      := k.z
        orient := ⟨1 - k.orient.val, by omega⟩ } := by
  rcases k with ⟨⟨vx, hx⟩, ⟨vy, hy⟩, ⟨vz, hz⟩, ⟨vo, ho⟩⟩
  have hcases : vx = 0 ∨ vx = 1 ∨ vx = 2 ∨ vx = 3 ∨ vx = 4 := by omega
  rcases hcases with rfl | rfl | rfl | rfl | rfl <;>
    simp only [walk_klein_x, step_klein_x] <;>
    decide +revert

/--
Теорема 4 (Фундаментальный закон бутылки Клейна):
Двойной обход через неориентируемую склейку (10 шагов вдоль `x`) полностью
восстанавливает исходную координату и исходную ориентацию поверхности.
-/
theorem klein_double_wrap_identity (k : KleinCoord) :
    walk_klein_x 10 k = k := by
  have h10 : walk_klein_x 10 k = walk_klein_x 5 (walk_klein_x 5 k) := rfl
  rw [h10, klein_single_wrap_flips_orientation, klein_single_wrap_flips_orientation]
  rcases k with ⟨x, ⟨vy, hy⟩, z, ⟨vo, ho⟩⟩
  simp only [KleinCoord.mk.injEq]
  refine ⟨trivial, Fin.ext ?_, trivial, Fin.ext ?_⟩ <;> dsimp <;> omega

end EulerKernel
