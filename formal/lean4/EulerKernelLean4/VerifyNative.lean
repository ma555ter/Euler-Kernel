import EulerKernelLean4.Cell

namespace EulerKernel

instance : Nonempty Cell := ⟨cell_i⟩

@[extern "lean_step_cell_native"]
opaque step_cell_native (c : @& Cell) : Cell × UInt32

/-- Детерминированный LCG-генератор для 10 000 тестовых векторов -/
def nextSeed (s : UInt64) : UInt64 :=
  s * 6364136223846793005 + 1442695040888963407

def mkTestCell (seed : UInt64) : Cell :=
  let s1 := nextSeed seed
  let s2 := nextSeed s1
  let s3 := nextSeed s2
  let s4 := nextSeed s3
  {
    phase          := s1.toUInt32
    mod_4          := (s1 >>> 32).toUInt32 &&& 3
    direction      := (s2.toUInt32) &&& 1
    entropy_arrow  := ((s2 >>> 8).toUInt32) &&& 1
    next_unpack    := s3.toUInt32
    next_archive   := (s3 >>> 32).toUInt32
    turns_to_close := if (s4 &&& 7) == 0 then 0 else ((s4 >>> 4).toUInt32 &&& 15) + 1
    closed         := (s4 &&& 16) != 0
  }

end EulerKernel

open EulerKernel

def main : IO Unit := do
  IO.println "=== Differential Verification: x86-64 NASM (_step_cell) vs Lean 4 Spec ==="

  -- 1. Проверка эталонной траектории cell_i (такты 1..4)
  let mut cur := cell_i
  for step in [1:5] do
    let leanRes := step_cell cur
    let asmRes  := step_cell_native cur
    if leanRes != asmRes then
      throw <| IO.userError s!"MISMATCH on cell_i step {step}: Lean={repr leanRes} vs NASM={repr asmRes}"
    IO.println s!"[OK] cell_i step {step}: phase={asmRes.1.phase}, mod_4={asmRes.1.mod_4}, arrow={asmRes.1.entropy_arrow}, closed={asmRes.1.closed}, eax={asmRes.2}"
    cur := asmRes.1

  -- 2. Стресс-тест на 10 000 случайных и граничных состояниях Cell
  let mut seed : UInt64 := 0x1680000000000024
  for i in [0:10000] do
    seed := nextSeed seed
    let c := mkTestCell seed
    let leanRes := step_cell c
    let asmRes  := step_cell_native c
    if leanRes != asmRes then
      throw <| IO.userError s!"MISMATCH at vector #{i} for input {repr c}:\n  Lean: {repr leanRes}\n  NASM: {repr asmRes}"

  IO.println "[PASS] 10,000 / 10,000 random & boundary 32-bit states matched bit-for-bit!"
