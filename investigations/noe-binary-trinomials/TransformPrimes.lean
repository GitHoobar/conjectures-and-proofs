import Mathlib

namespace Noe

/-- A prime of Noe's form supports a number-theoretic transform of length 2^n. -/
theorem transform_root {n k p : ℕ} (hk : n < k) (shape : p = 1 + 2^n + 2^k)
    (hp : p.Prime) : ∃ w : (ZMod p)ˣ, orderOf w = 2^n := by
  let : Fact p.Prime := ⟨hp⟩
  obtain ⟨g,hg⟩ := IsCyclic.exists_ofOrder_eq_natCard (α := (ZMod p)ˣ)
  rw [Nat.card_eq_fintype_card, ZMod.card_units] at hg
  have hdiv : 2^n ∣ p-1 := by
    rw [shape, Nat.add_assoc, Nat.add_sub_cancel_left]
    exact dvd_add (dvd_refl _) (pow_dvd_pow 2 hk.le)
  have nonzero : orderOf g ≠ 0 := by rw [hg]; have := hp.one_lt; omega
  exact ⟨g^(orderOf g / 2^n), orderOf_pow_orderOf_div nonzero (hg ▸ hdiv)⟩

theorem example_modulus : 12289 = 1 + 2^12 + 2^13 ∧ Nat.Prime 12289 := by norm_num

set_option exponentiation.threshold 5000 in
set_option maxRecDepth 12000 in
theorem example_root : orderOf (1331 : ZMod 12289) = 4096 := by
  apply orderOf_eq_prime_pow (p := 2) (n := 11)
  · rw [show (2:ℕ)^11 = 2048 by decide]
    have h := mt (ZMod.natCast_eq_natCast_iff' (1331^2048) 1 12289).mp (by decide)
    simpa only [Nat.cast_pow, Nat.cast_ofNat, Nat.cast_one] using h
  · rw [show (2:ℕ)^(11+1) = 4096 by decide]
    have h := (ZMod.natCast_eq_natCast_iff' (1331^4096) 1 12289).mpr (by decide)
    simpa only [Nat.cast_pow, Nat.cast_ofNat, Nat.cast_one] using h

end Noe
