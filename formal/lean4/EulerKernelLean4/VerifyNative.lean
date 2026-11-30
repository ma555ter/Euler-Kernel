import EulerKernelLean4.Cell
import EulerKernelLean4.Cell168
import EulerKernelLean4.OctoVec
namespace EulerKernel
instance : Nonempty Cell := ⟨cell_i⟩
instance : Nonempty OctoVec := ⟨e0⟩
@[extern "lean_step_cell_native"]
opaque step_cell_native (c : @& Cell) : Cell × UInt32
@[extern "lean_octo_mul_native"]
opaque octo_mul_native (a b : @& OctoVec) : OctoVec
@[extern "lean_verify_klein_5x5x5_native"]
opaque verify_klein_5x5x5_native : Unit → UInt32
@[extern "lean_verify_avx2_native"]
opaque verify_avx2_native (octos : @& List OctoVec) : UInt32 × UInt32
@[extern "lean_verify_fractal_db_native"]
opaque verify_fractal_db_native : Unit → UInt32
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
def mkSmallOcto (seed : UInt64) : OctoVec :=
let s1 := nextSeed seed
let s2 := nextSeed s1
let bound (u : UInt64) : Int := (Int.ofNat (u.toNat % 801)) - 400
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
def basisList : List OctoVec := [e0, e1, e2, e3, e4, e5, e6, e7]
end EulerKernel
open EulerKernel
def main : IO Unit := do
IO.println "=== 1. Differential Verification: x86-64 NASM (_step_cell) vs Cell.lean ==="
let s1 := step_cell cell_i
if s1 != step_cell_native cell_i then
throw <| IO.userError "MISMATCH on cell_i step 1"
let s2 := step_cell s1.1
if s2 != step_cell_native s1.1 then
throw <| IO.userError "MISMATCH on cell_i step 2"
let s3 := step_cell s2.1
if s3 != step_cell_native s2.1 then
throw <| IO.userError "MISMATCH on cell_i step 3"
let mut seed : UInt64 := 0x1680000000000024
for i in List.range 10000 do
seed := nextSeed seed
let c := mkTestCell seed
if step_cell c != step_cell_native c then
throw <| IO.userError s!"MISMATCH in _step_cell at vector #{i}"
IO.println "[PASS] _step_cell: 10,000 / 10,000 states matched bit-for-bit!"
IO.println "=== 2. Differential Verification: src/fano_octonion.asm (_fano_mul_octonion) vs OctoVec.lean ==="
for a in basisList do
for b in basisList do
if (a ⋆ b) != octo_mul_native a b then
throw <| IO.userError "BASIS MISMATCH in _fano_mul_octonion"
IO.println "[PASS] _fano_mul_octonion: all 64 basis pairs e_i * e_j matched bit-for-bit!"
for i in List.range 10000 do
seed := nextSeed seed
let a := mkTestOcto seed
seed := nextSeed seed
let b := mkTestOcto seed
if (a ⋆ b) != octo_mul_native a b then
throw <| IO.userError s!"OCTONION MISMATCH at vector #{i}"
IO.println "[PASS] _fano_mul_octonion: 10,000 / 10,000 random 8D octonions matched bit-for-bit!"
IO.println "=== 3. Differential Verification: src/klein_5x5x5.asm vs FractalKlein.lean & Cell168.lean ==="
let kleinCode := verify_klein_5x5x5_native ()
if kleinCode != 0 then
throw <| IO.userError s!"KLEIN 5x5x5 VERIFICATION FAILED with code {kleinCode}"
IO.println "[PASS] _klein_init_cluster: all 125 nodes (750 neighbor edges), Mobius wrap (5 steps) & double-wrap identity (10 steps) verified!"
IO.println "[PASS] _klein_step_168: 336 ticks (2x168 cycles) of (mod 24 x mod 21) & exact 168-tick closure matched bit-for-bit!"
IO.println "=== 4. Differential Verification: src/simd_avx2.asm (256-bit YMM AVX2) vs OctoVec.norm_sq & Cell168 ==="
let mut octoCluster : List OctoVec := []
let mut expectedEnergy : Int := 0
for _ in List.range 125 do
seed := nextSeed seed
let v := mkSmallOcto seed
octoCluster := octoCluster ++ [v]
expectedEnergy := expectedEnergy + norm_sq v
let (avxStatus, avxEnergy) := verify_avx2_native octoCluster
if avxStatus == 100 then
IO.println "[SKIP] Host CPU does not expose AVX2; skipping 256-bit YMM hardware check."
else if avxStatus != 0 then
throw <| IO.userError s!"AVX2 CLUSTER VERIFICATION FAILED with code {avxStatus}"
else
if avxEnergy.toNat != expectedEnergy.toNat then
throw <| IO.userError s!"AVX2 ENERGY MISMATCH: Lean norm_sq sum={expectedEnergy} vs AVX2 ymm={avxEnergy}"
IO.println s!"[PASS] _fano_cluster_energy_avx2: 256-bit YMM horizontal norm sum ({avxEnergy}) matched Lean 4 norm_sq sum bit-for-bit!"
IO.println "[PASS] _klein_step_cluster_avx2: 125-node cluster closed synchronously on tick 168!"
IO.println "=== 5. Differential Verification: src/fractal_db.asm & src/db_ops.asm ==="
let dbCode := verify_fractal_db_native ()
if dbCode != 0 then
throw <| IO.userError s!"FRACTAL DB VERIFICATION FAILED with code {dbCode}"
IO.println "[PASS] _db_arena_init / _db_put / _db_get: 1,000 keys (including base-125 multi-level unpacks) verified!"
IO.println "[PASS] _db_arena_rebase & _db_fractal_archive: full pointer relocation & 7-bit Fano XOR-fold verified!"
