import OddCover
import Mathlib

namespace NoeOddCertificates

def trace : ℕ → ℤ
  | 0 => 2
  | 1 => -1
  | n+2 => -trace (n+1) - 2*trace n

private theorem trace_reduce {R : Type*} [CommRing R] (u v : R) (hs : u+v = -1)
    (hp : u*v = 2) (k : ℕ) : (trace k : R) = u^k + v^k := by
  induction k using Nat.twoStepInduction with
  | zero => norm_num [trace]
  | one => simpa [trace] using hs.symm
  | more n h0 h1 =>
    simp only [trace, Int.cast_sub, Int.cast_neg, Int.cast_mul, Int.cast_ofNat, h0, h1]
    calc
      _ = (u+v) * (u^(n+1)+v^(n+1)) - u*v * (u^n+v^n) := by rw [hs,hp]; ring
      _ = u^(n+2) + v^(n+2) := by ring

theorem test_trace {p L j : ℕ} (hL : (2 : ZMod p)^L = 1)
    (hz : P ((2 : ZMod p)^j) = 0 ∨ Q ((2 : ZMod p)^j) = 0) :
    (trace L : ZMod p) = 2 := by
  let x : ZMod p := 2^j
  have hx : x^L = 1 := by
    dsimp [x]
    rw [←pow_mul,Nat.mul_comm,pow_mul,hL,one_pow]
  have aux : ∀ u : ZMod p, u^L = 1 → u*(-1-u) = 2 → (trace L : ZMod p) = 2 := by
    intro u hu hv
    have hv' := congrArg (fun t : ZMod p => t^L) hv
    simp only [mul_pow, hu, one_mul, hL] at hv'
    rw [trace_reduce u (-1-u) (by ring) hv,hu,hv']
    ring
  rcases hz with ha | hb
  · apply aux (2*x)
    · rw [mul_pow,hL,hx,one_mul]
    · change P x = 0 at ha
      unfold P at ha
      linear_combination -2*ha
  · apply aux x hx
    change Q x = 0 at hb
    unfold Q at hb
    linear_combination -hb

end NoeOddCertificates
