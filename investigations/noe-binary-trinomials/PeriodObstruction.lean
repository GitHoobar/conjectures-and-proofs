import Mathlib

namespace Noe

/-- If x has odd order dividing 2h+1, its square root in that cyclic
subgroup cannot be -1 in odd characteristic. -/
private theorem odd_order_square {K : Type*} [Field K] {x : K} {h : ℕ}
    (period : x ^ (2*h+1) = 1) (two : (2 : K) ≠ 0) :
    1 + x + 2 * x ^ (h+1) ≠ 0 := by
  let y := x ^ (h+1)
  have square : y^2 = x := by
    dsimp [y]
    rw [← pow_mul, show (h+1)*2 = (2*h+1)+1 by omega, pow_succ, period, one_mul]
  have oddPow : y^(2*h+1) = 1 := by
    dsimp [y]
    rw [← pow_mul, Nat.mul_comm, pow_mul, period, one_pow]
  intro bad
  have hz : (1+y)^2 = 0 := by
    change 1 + x + 2 * y = 0 at bad
    linear_combination bad + square
  have hy : y = -1 := by
    have := (sq_eq_zero_iff.mp hz)
    linear_combination this
  rw [hy, pow_succ, pow_mul, neg_one_sq, one_pow, one_mul] at oddPow
  apply two
  linear_combination -oddPow

/-- For each odd m=2h+1, infinitely many choices of the upper exponent
escape all prime factors of 2^(n*m)-1 at once. -/
theorem escape (n h t : ℕ) (hn : 0 < n) :
    Nat.Coprime (1 + 2^n + 2^(1+n*(h+1)+n*(2*h+1)*t)) (2^(n*(2*h+1))-1) := by
  by_contra bad
  obtain ⟨p,hp,hd,hm⟩ := Nat.Prime.not_coprime_iff_dvd.mp bad
  let : Fact p.Prime := ⟨hp⟩
  have hm0 := (ZMod.natCast_eq_zero_iff _ p).2 hm
  have hpos : 0 < (2:ℕ)^(n*(2*h+1)) := by positivity
  rw [Nat.cast_sub hpos] at hm0
  push_cast at hm0
  have per : (2 : ZMod p)^(n*(2*h+1)) = 1 := sub_eq_zero.mp hm0
  have two : (2 : ZMod p) ≠ 0 := by
    intro he
    rw [he, zero_pow (by positivity : n*(2*h+1) ≠ 0)] at per
    exact zero_ne_one per
  have hterm := (ZMod.natCast_eq_zero_iff _ p).2 hd
  push_cast at hterm
  rw [pow_add, pow_mul (2 : ZMod p) (n*(2*h+1)) t, per, one_pow, mul_one,
      pow_add, pow_one, pow_mul] at hterm
  exact odd_order_square (x := (2 : ZMod p)^n) (by rwa [← pow_mul]) two hterm

end Noe
