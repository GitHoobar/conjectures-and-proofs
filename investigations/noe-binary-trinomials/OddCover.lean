import Mathlib

/-! Odd exponents in a finite modular covering of Noe’s binary trinomials. -/

namespace NoeOddCertificates

def P {R : Type*} [CommRing R] (z : R) : R := 2 * z^2 + z + 1
def Q {R : Type*} [CommRing R] (z : R) : R := z^2 + z + 2

/-- Distinct odd primes are needed for three test positions. The equalities hold in
every commutative ring, including the residue field of each prospective covering prime. -/
theorem bezout {R : Type*} [CommRing R] (z : R) :
    (z - 2) * P z + (5 - 2*z) * Q z = 8 ∧
    (4*z^3 - 2*z^2 + 1) * P z - z * P (2*z^2) = 1 ∧
    (4*z^3 - 12*z^2 + 6*z - 2) * P z + (5 - 2*z) * Q (2*z^2) = 8 := by
  unfold P Q
  constructor
  · ring
  constructor <;> ring

theorem shared_root_impossible {F : Type*} [Field F] (h2 : (2 : F) ≠ 0) (z : F) :
    ¬ (P (2*z^2) = 0 ∧ Q (2*z^2) = 0) ∧
    ¬ (P z = 0 ∧ P (2*z^2) = 0) ∧
    ¬ (P z = 0 ∧ Q (2*z^2) = 0) := by
  have h8 : (8 : F) ≠ 0 := by
    rw [show (8 : F) = 2^3 by ring]
    exact pow_ne_zero _ h2
  constructor
  · rintro ⟨h, h'⟩
    have he := (bezout (2*z^2)).1
    rw [h, h'] at he
    simpa [h8] using he.symm
  constructor
  · rintro ⟨h, h'⟩
    have he := (bezout z).2.1
    rw [h, h'] at he
    simpa using he.symm
  · rintro ⟨h, h'⟩
    have he := (bezout z).2.2
    rw [h, h'] at he
    simpa [h8] using he.symm

theorem discriminant {R : Type*} [CommRing R] (z : R) (hz : P z = 0 ∨ Q z = 0) :
    ∃ y : R, y^2 = -7 := by
  rcases hz with h | h
  · refine ⟨4*z + 1, ?_⟩
    unfold P at h
    linear_combination 8*h
  · refine ⟨2*z + 1, ?_⟩
    unfold Q at h
    linear_combination 4*h

private theorem seven_test (j : ℕ) :
    P ((2 : ZMod 7)^j) ≠ 0 ∧ Q ((2 : ZMod 7)^j) ≠ 0 := by
  have h : (2 : ZMod 7)^j = 2^(j%3) := calc
    _ = (2 : ZMod 7)^(j%3+3*(j/3)) := by rw [Nat.mod_add_div]
    _ = _ := by rw [pow_add,pow_mul,show (2 : ZMod 7)^3 = 1 by decide,one_pow,mul_one]
  rw [h]
  have := Nat.mod_lt j (by decide : 0 < 3)
  interval_cases j % 3 <;> decide

theorem split_class {p j : ℕ} (hp : p.Prime) (hp2 : p ≠ 2)
    (hroot : P ((2 : ZMod p)^j) = 0 ∨ Q ((2 : ZMod p)^j) = 0) :
    p % 7 = 1 ∨ p % 7 = 2 ∨ p % 7 = 4 := by
  let : Fact p.Prime := ⟨hp⟩
  let : Fact (Nat.Prime 7) := ⟨by decide⟩
  have h7 : p ≠ 7 := by
    rintro rfl
    exact hroot.elim (seven_test j).1 (seven_test j).2
  have hpn : (7 : ZMod p) ≠ 0 := by
    intro hzero
    have hd : p ∣ 7 := (ZMod.natCast_eq_zero_iff 7 p).mp (by exact_mod_cast hzero)
    exact h7 (((Nat.dvd_prime (by decide : Nat.Prime 7)).mp hd).resolve_left hp.ne_one)
  have hnp : (p : ZMod 7) ≠ 0 := by
    intro hzero
    exact h7 (((Nat.dvd_prime hp).mp ((ZMod.natCast_eq_zero_iff p 7).mp hzero)).resolve_left (by decide)).symm
  obtain ⟨y,hy⟩ := discriminant _ hroot
  have hsq : legendreSym p (-7) = 1 := by
    apply (legendreSym.eq_one_iff p (by simpa using hpn : (((-7 : ℤ) : ZMod p) ≠ 0))).2
    exact ⟨y, by simpa [pow_two] using hy.symm⟩
  have qr := legendreSym.quadratic_reciprocity' (p:=p) (q:=7) hp2 (by decide)
  rw [show 7 / 2 = 3 by decide, Nat.mul_comm _ 3, pow_mul, show (-1 : ℤ)^3 = -1 by decide] at qr
  rw [legendreSym.at_neg hp2, ZMod.χ₄_eq_neg_one_pow (hp.mod_two_eq_one_iff_ne_two.mpr hp2)] at hsq
  have hsym : legendreSym 7 (p : ℤ) = 1 := qr.trans hsq
  obtain ⟨u,hu⟩ := (legendreSym.eq_one_iff' 7 hnp).1 hsym
  have he := congrArg ZMod.val hu
  rw [ZMod.val_natCast] at he
  have hn0 := (ZMod.val_ne_zero (p : ZMod 7)).mpr hnp
  rw [ZMod.val_natCast] at hn0
  have vals : ∀ v : ZMod 7, (v*v).val = 0 ∨ (v*v).val = 1 ∨ (v*v).val = 2 ∨ (v*v).val = 4 := by decide
  rw [he] at hn0 ⊢
  exact (vals u).resolve_left hn0

/-- A collection of odd primes with a common exponent period covers every k>n. -/
def Covers (S : Set ℕ) (L n : ℕ) : Prop :=
  ∀ k, n < k → ∃ p ∈ S, p.Prime ∧ p ≠ 2 ∧ (2 : ZMod p)^L = 1 ∧
    1 + (2 : ZMod p)^n + (2 : ZMod p)^k = 0

private theorem stepValue (p s : ℕ) :
    (2 : ZMod p)^(2*s+1) = 2 * ((2 : ZMod p)^s)^2 := by
  rw [pow_succ, Nat.mul_comm 2 s, pow_mul]
  ring

private theorem odd_nonzero {p : ℕ} (hp : p.Prime) (h : p ≠ 2) : (2 : ZMod p) ≠ 0 := by
  intro h0
  have hd : p ∣ 2 := (ZMod.natCast_eq_zero_iff 2 p).mp (by exact_mod_cast h0)
  exact h (((Nat.dvd_prime (by decide : Nat.Prime 2)).mp hd).resolve_left hp.ne_one)

theorem three_witnesses {S : Set ℕ} {L s : ℕ} (hL : 0 < L) (h : Covers S L (2*s+1)) :
    ∃ a ∈ S, ∃ b ∈ S, ∃ c ∈ S,
      a.Prime ∧ b.Prime ∧ c.Prime ∧ a ≠ b ∧ a ≠ c ∧ b ≠ c ∧
      (a % 7 = 1 ∨ a % 7 = 2 ∨ a % 7 = 4) ∧
      (b % 7 = 1 ∨ b % 7 = 2 ∨ b % 7 = 4) ∧
      (c % 7 = 1 ∨ c % 7 = 2 ∨ c % 7 = 4) := by
  let n := 2*s+1
  have hmul : 2*n+2 ≤ L*(2*n+2) := Nat.le_mul_of_pos_left _ hL
  obtain ⟨a, ha, hpa, h2a, _, hfa⟩ := h (2*n+1) (by dsimp [n]; omega)
  have hA : P (2*((2 : ZMod a)^s)^2) = 0 := by
    rw [← stepValue a s]
    change P ((2 : ZMod a)^n) = 0
    rw [stepValue a n] at hfa
    unfold P
    linear_combination hfa
  let k := L*(2*n+2)+1-n
  have hk : n < k := by dsimp [k]; omega
  obtain ⟨b, hb, hpb, h2b, hlb, hfb⟩ := h k hk
  have hkn : k+n = L*(2*n+2)+1 := by dsimp [k]; omega
  have hprod : (2 : ZMod b)^k * 2^n = 2 := by
    rw [← pow_add,hkn,pow_succ,pow_mul,hlb,one_pow,one_mul]
  have hB : Q (2*((2 : ZMod b)^s)^2) = 0 := by
    rw [←stepValue b s]
    change Q ((2 : ZMod b)^n) = 0
    change 1 + (2 : ZMod b)^n + 2^k = 0 at hfb
    unfold Q
    linear_combination ((2 : ZMod b)^n)*hfb - hprod
  obtain ⟨c, hc, hpc, h2c, hlc, hfc⟩ := h (L*(2*n+2)+s) (by change n < _; omega)
  have hC : P ((2 : ZMod c)^s) = 0 := by
    have hshift : (2 : ZMod c)^(L*(2*n+2)+s) = 2^s := by
      rw [pow_add, pow_mul, hlc, one_pow, one_mul]
    rw [hshift] at hfc
    rw [stepValue c s] at hfc
    unfold P
    linear_combination hfc
  refine ⟨a, ha, b, hb, c, hc, hpa, hpb, hpc, ?_, ?_, ?_,
    split_class (j := 2*s+1) hpa h2a (Or.inl (by rwa [stepValue])),
    split_class (j := 2*s+1) hpb h2b (Or.inr (by rwa [stepValue])),
    split_class hpc h2c (Or.inl hC)⟩
  · rintro rfl
    let : Fact a.Prime := ⟨hpa⟩
    exact (shared_root_impossible (odd_nonzero hpa h2a) _).1 ⟨hA,hB⟩
  · rintro rfl
    let : Fact a.Prime := ⟨hpa⟩
    exact (shared_root_impossible (odd_nonzero hpa h2a) _).2.1 ⟨hC,hA⟩
  · rintro rfl
    let : Fact b.Prime := ⟨hpb⟩
    exact (shared_root_impossible (odd_nonzero hpb h2b) _).2.2 ⟨hC,hB⟩

end NoeOddCertificates
