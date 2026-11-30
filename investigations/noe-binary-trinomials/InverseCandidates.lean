import Mathlib

namespace Noe.Inverse

/-- Repeated squaring with reduction after every step. -/
def squares (N : ℕ) : ℕ → ℕ → ℕ
  | 0, a => a % N
  | h+1, a => squares N h ((a*a) % N)

private theorem squares_spec (N h a : ℕ) :
    ((squares N h a : ℕ) : ZMod N) = (a : ZMod N)^(2^h) := by
  induction h generalizing a with
  | zero => simp [squares]
  | succ h ih =>
    rw [squares, ih]
    simp only [ZMod.natCast_mod, Nat.cast_mul]
    rw [← sq, ← pow_mul, pow_succ, Nat.mul_comm 2]

/-- An element of sufficiently large power-of-two order forces every prime
factor above the square-root threshold (the Proth primality argument). -/
theorem prime_of_squares {N h a : ℕ} (nontrivial : 1 < N) (oddN : Odd N)
    (bound : N < (2^(h+1)+1)^2)
    (cert : squares N h a = N-1) : N.Prime := by
  by_contra composite
  let p := N.minFac
  have hp : p.Prime := Nat.minFac_prime (by omega)
  have divides : p ∣ N := Nat.minFac_dvd _
  let : Fact p.Prime := ⟨hp⟩
  have oddp := oddN.of_dvd_nat divides
  have large : 2 < p := by obtain ⟨u,hu⟩ := oddp; have := hp.two_le; omega
  let : Fact (2 < p) := ⟨large⟩
  have residue : (a : ZMod N)^(2^h) = -1 := by
    rw [← squares_spec, cert, Nat.cast_sub (by omega)]
    simp
  have mapped := congrArg (ZMod.castHom divides (ZMod p)) residue
  have half : (a : ZMod p)^(2^h) = -1 := by simpa only [map_pow, map_natCast, map_neg, map_one] using mapped
  have full : (a : ZMod p)^(2^(h+1)) = 1 := by
    rw [pow_succ, pow_mul, half]; norm_num
  have ord : orderOf (a : ZMod p) = 2^(h+1) :=
    orderOf_eq_prime_pow (half ▸ CharP.neg_one_ne_one (ZMod p) p) full
  have nz : (a : ZMod p) ≠ 0 := by
    intro hz
    rw [hz, zero_pow (by positivity : 2^(h+1) ≠ 0)] at full
    exact zero_ne_one full
  have hd := ZMod.orderOf_dvd_card_sub_one nz
  rw [ord] at hd
  have le := Nat.le_of_dvd (show 0 < p-1 by omega) hd
  have sq := Nat.minFac_sq_le_self (by omega : 0 < N) composite
  have step : 2^(h+1)+1 ≤ p := by omega
  exact (not_lt_of_ge (le_trans (Nat.pow_le_pow_left step 2) sq)) bound

set_option exponentiation.threshold 1000 in
set_option maxRecDepth 10000 in
theorem candidate_358 : Nat.Prime (1 + 2^358 + 2^441) :=
  prime_of_squares (h := 357) (a := 3286697469074802212911239060879749099925583169981648802120288314118072649662550979789450252888807025604699630297762854118414564753086)
    (by decide) (by exact ⟨2839213766779714416208296418130340559048065051369910771641699512509690832732944476404305233376767067297784032986852055648957416603648, by decide⟩) (by decide) (by decide)

set_option exponentiation.threshold 1000 in
set_option maxRecDepth 10000 in
theorem candidate_478 : Nat.Prime (1 + 2^478 + 2^523) :=
  prime_of_squares (h := 477) (a := 13809798486432271831327141357548812453590102811021576623087348433969095890891978345872554765353358538681160027651244921773177363946697739974084783241484624770)
    (by decide) (by exact ⟨13729595320261609648532591097191709134192594746074829393556760039764943761415265275712471752025424148217475559279356694440634151827295218622107967617893400576, by decide⟩) (by decide) (by decide)

private theorem divides_progression (p n k L : ℕ)
    (per : (2 : ZMod p)^L = 1) (hit : 1 + (2 : ZMod p)^n + 2^k = 0)
    (s t : ℕ) : p ∣ 1 + 2^(n + L*s) + 2^(k + L*t) := by
  apply (ZMod.natCast_eq_zero_iff _ p).mp
  push_cast
  simpa only [pow_add, pow_mul, per, one_pow, mul_one] using hit

set_option maxRecDepth 12000 in
set_option exponentiation.threshold 2000 in
theorem aligned_358 (s t : ℕ) :
    (41 ∣ 1 + 2^(358 + 780*s) + 2^(375 + 780*t)) ∧
    (313 ∣ 1 + 2^(358 + 780*s) + 2^(765 + 780*t)) := by
  constructor <;> apply divides_progression <;> decide

set_option maxRecDepth 12000 in
set_option exponentiation.threshold 2000 in
theorem aligned_478 (s t : ℕ) :
    (41 ∣ 1 + 2^(478 + 1020*s) + 2^(495 + 1020*t)) ∧
    (409 ∣ 1 + 2^(478 + 1020*s) + 2^(1005 + 1020*t)) := by
  constructor <;> apply divides_progression <;> decide

end Noe.Inverse
