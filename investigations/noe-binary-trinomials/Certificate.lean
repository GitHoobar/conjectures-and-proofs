import OMAStatements.S_oeis_a133832
import Mathlib

namespace Noe

private theorem reduce_exponent {K : Type*} [Monoid K] (x : K) (L k : ℕ)
    (period : x^L = 1) : x^(k % L) = x^k := by
  calc
    x^(k % L) = x^(k % L) * (x^L)^(k/L) := by simp [period]
    _ = x^(k % L + L*(k/L)) := by rw [pow_add, pow_mul]
    _ = x^k := by rw [Nat.mod_add_div]

/-- A complete row of nontrivial gcds yields a disproof of the upstream
proposition. The shift by L ensures each common prime factor is proper. -/
theorem disproof_of_cover (a L : ℕ) (hL : 0 < L)
    (cover : ∀ r < L, ¬ Nat.Coprime (1 + 2^a + 2^r) (2^L - 1)) :
    ¬ (type_of% @OMA.S_oeis_a133832.main) := by
  intro noe
  obtain ⟨k, _, prime⟩ := noe (a+L) (by omega)
  obtain ⟨p,hp,hd,hm⟩ :=
    Nat.Prime.not_coprime_iff_dvd.mp (cover (k%L) (Nat.mod_lt _ hL))
  let : Fact p.Prime := ⟨hp⟩
  have hpos : 0 < (2:ℕ)^L := by positivity
  have hm0 := (ZMod.natCast_eq_zero_iff _ p).2 hm
  rw [Nat.cast_sub hpos] at hm0
  push_cast at hm0
  have per : (2 : ZMod p)^L = 1 := sub_eq_zero.mp hm0
  have hd0 := (ZMod.natCast_eq_zero_iff _ p).2 hd
  push_cast at hd0
  rw [reduce_exponent (2 : ZMod p) L k per] at hd0
  have factor : p ∣ 1 + 2^(a+L) + 2^k := by
    apply (ZMod.natCast_eq_zero_iff _ p).mp
    push_cast
    rwa [pow_add, per, mul_one]
  have one_lt : 1 < (2:ℕ)^L := one_lt_pow₀ (by decide) hL.ne'
  have small := Nat.le_of_dvd (show 0 < 2^L-1 by omega) hm
  have growth : (2:ℕ)^L ≤ 2^(a+L) := Nat.pow_le_pow_right (by decide) (by omega)
  have proper : p < 1 + 2^(a+L) + 2^k := by
    calc
      p ≤ 2^L-1 := small
      _ < 2^L := Nat.sub_lt hpos (by decide)
      _ ≤ 2^(a+L) := growth
      _ < _ := (Nat.lt_add_of_pos_left (by decide : 0 < 1)).trans_le (Nat.le_add_right _ _)
  rcases (Nat.dvd_prime prime).mp factor with trivial | self
  · exact hp.ne_one trivial
  · exact (ne_of_lt proper) self

/-- A positive resolution would give unbounded primes with precisely three
distinct powers of two in their binary expansion. -/
theorem unbounded_of_conjecture (noe : type_of% @OMA.S_oeis_a133832.main) (B : ℕ) :
    ∃ n k : ℕ, 0 < n ∧ n < k ∧ B < 1 + 2^n + 2^k ∧ Nat.Prime (1 + 2^n + 2^k) := by
  obtain ⟨k,hk,hp⟩ := noe (B+1) (by omega)
  refine ⟨B+1, k, by omega, hk, ?_, hp⟩
  calc
    B < B+1 := by omega
    _ < 2^(B+1) := Nat.lt_two_pow_self
    _ ≤ _ := (Nat.le_add_left _ _).trans (Nat.le_add_right _ _)

end Noe
