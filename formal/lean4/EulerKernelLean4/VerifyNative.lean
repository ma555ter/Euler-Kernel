import EulerKernelLean4.Cell
import EulerKernelLean4.OctoVec

namespace EulerKernel

instance : Nonempty Cell := ⟨cell_i⟩
instance : Nonempty OctoVec := ⟨e0⟩

@[extern "lean_step_cell_native"]
opaque step_cell_native (c : @& Cell) : Cell × UInt32

@[extern "lean_octo_mul_native"]
opaque octo_mul_native (a b : @& OctoVec) : OctoVec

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

def mkTestOcto (seed : UInt64) : OctoVec :=
  let s1 := nextSeed seed
  let s2 := nextSeed s1
  let bound (u : UInt64) : Int := (Int.ofNat (u.toNat % 10001)) - 5000
  {
    e0 := bound s1
    e1 := bound (s1 >>> 16)
    e2 := bound (s1 >>> 32)
    e3 := bound (s1 >>> 48)
    e4 := bound s2
    e5 := bound (s2 >>> 16)
    e6 := bound (s2 >>> 32)
    e7 := bound (s2 >>> 48)
  }

end EulerKernel

open EulerKernel

def main : IO Unit := do
  IO.println "=== 1. Differential Verification: x86-64 NASM (_step_cell) vs Lean 4 Spec ==="
  let mut cur := cell_i
  for step in [1:5] do
    let leanRes := step_cell cur
    let asmRes  := step_cell_native cur
    if leanRes != asmRes then
      throw <| IO.userError s!"MISMATCH on cell_i step {step}: Lean={repr leanRes} vs NASM={repr asmRes}"
    cur := asmRes.1

  let mut seed : UInt64 := 0x1680000000000024
  for i in [0:10000] do
    seed := nextSeed seed
    let c := mkTestCell seed
    if step_cell c != step_cell_native c then
      throw <| IO.userError s!"MISMATCH in _step_cell at vector #{i}"
  IO.println "[PASS] _step_cell: 10,000 / 10,000 states matched bit-for-bit!"

  IO.println "=== 2. Differential Verification: src/fano_octonion.asm (_fano_mul_octonion) vs OctoVec.lean ==="
  let basis := [e0, e1, e2, e3, e4, e5, e6, e7]
  for a in basis do
    for b in basis do
      let leanProd := a ⋆ b
      let asmProd  := octo_mul_native a b
      if leanProd != asmProd then
        throw <| IO.userError s!"BASIS MISMATCH: Lean={repr leanProd} vs NASM={repr asmProd}"
  IO.println "[PASS] _fano_mul_octonion: all 64 basis pairs e_i * e_j matched bit-for-bit!"

  for i in [0:10000] do
    seed := nextSeed seed
    let a := mkTestOcto seed
    seed := nextSeed seed
    let b := mkTestOcto seed
    let leanProd := a ⋆ b
    let asmProd  := octo_mul_native a b
    if leanProd != asmProd then
      throw <| IO.userError s!"OCTONION MISMATCH at vector #{i}:\n  a={repr a}\n  b={repr b}\n  Lean={repr leanProd}\n  NASM={repr asmProd}"
  IO.println "[PASS] _fano_mul_octonion: 10,000 / 10,000 random 8D octonions matched bit-for-bit!"
