import ResetCertificate
import Mathlib.Data.Fintype.BigOperators
import Mathlib.Data.List.OfFn
import Mathlib.Algebra.BigOperators.Fin

namespace ResetCertificate

/-- A row must survive every input prefix shorter than its claimed bound. -/
theorem row_after {α σ : Type*} [DecidableEq σ] (M : DFA α σ)
    {rows : List (Row σ)} (valid : Valid M rows) (w : List α)
    {r : Row σ} (hr : r ∈ rows) (short : w.length < r.2) :
    ∃ t ∈ rows, t.1 ⊆ r.1.image (fun q => M.evalFrom q w) ∧ r.2 ≤ t.2 + w.length := by
  induction w generalizing r with
  | nil => exact ⟨r, hr, by simp, by simp⟩
  | cons a w ih =>
    simp only [List.length_cons] at short ⊢
    obtain ⟨s, hs, hstep, hweight⟩ := (valid r hr).2 (by omega) a
    obtain ⟨t, ht, htail, htailWeight⟩ := ih hs (by omega)
    refine ⟨t, ht, ?_, by omega⟩
    intro q hq
    obtain ⟨y, hy, rfl⟩ := Finset.mem_image.mp (htail hq)
    obtain ⟨x, hx, rfl⟩ := Finset.mem_image.mp (hstep hy)
    exact Finset.mem_image.mpr ⟨x, hx, rfl⟩

abbrev History (d : ℕ) := (j : Fin d) × (Fin j.val → Bool)

private theorem history_card (d : ℕ) : Fintype.card (History d) = 2^d - 1 := by
  have sum (n : ℕ) : (∑ i : Fin n, 2^(i.val) : ℕ) + 1 = 2^n := by
    induction n with
    | zero => simp
    | succ n ih =>
      rw [Fin.sum_univ_castSucc, pow_succ]
      simp only [Fin.val_castSucc, Fin.val_last]
      omega
  have h := sum d
  simp [History]
  omega

/-- The full tree of binary prefixes shorter than d always supplies a certificate. -/
theorem binary_upper {σ : Type*} [Fintype σ] [DecidableEq σ] (M : DFA Bool σ)
    (d : ℕ) (positive : 0 < d) (lower : ∀ w, M.IsSynchronizingWord w → d ≤ w.length) :
    ∃ rows, Valid M rows ∧ (∃ r ∈ rows, r.2 = d) ∧ rows.length = 2^d - 1 := by
  classical
  let row := fun (w : List Bool) =>
    ((Finset.univ.image (fun q => M.evalFrom q w)), d - w.length)
  let rows := (Finset.univ : Finset (History d)).toList.map (fun x => row (List.ofFn x.2))
  have listed (w : List Bool) (hs : w.length < d) : row w ∈ rows := by
    refine List.mem_map.mpr ⟨⟨⟨w.length, hs⟩, w.get⟩, Finset.mem_toList.mpr
      (Finset.mem_univ _), ?_⟩
    simp [List.ofFn_get]
  have valid : Valid M rows := by
    intro r hr
    obtain ⟨x, _, rfl⟩ := List.mem_map.mp hr
    let w := List.ofFn x.2
    have len : w.length < d := by simp [w]
    change 1 < (row w).1.card ∧ _
    constructor
    · by_contra! small
      have one := Finset.card_le_one.mp small
      have sync : M.IsSynchronizingWord w := ⟨M.evalFrom M.start w, fun q =>
        one _ (Finset.mem_image_of_mem _ (Finset.mem_univ q)) _
          (Finset.mem_image_of_mem _ (Finset.mem_univ M.start))⟩
      exact (Nat.not_le_of_gt len) (lower w sync)
    · intro big a
      change 1 < d - w.length at big
      refine ⟨row (w ++ [a]), listed _ (by simp; omega), ?_, ?_⟩
      · intro y hy
        obtain ⟨q, hq, rfl⟩ := Finset.mem_image.mp hy
        exact Finset.mem_image.mpr ⟨_, Finset.mem_image_of_mem _ hq,
          by simp [DFA.evalFrom_of_append, w]⟩
      · simp [row, w]
        omega
  refine ⟨rows, valid, ⟨row [], listed [] positive, by simp [row]⟩, ?_⟩
  simpa [rows] using history_card d

namespace ShiftRegister

def fill (d : ℕ) (b : Bool) : List.Vector Bool d :=
  ⟨List.replicate d b, by simp⟩

/-- State records the d most recent inputs, newest first. -/
def machine (d : ℕ) : DFA Bool (List.Vector Bool d) where
  step q a := ⟨(a :: q.val).take d, by simp [q.property]⟩
  start := fill d false
  accept := ∅

theorem evaluate (d : ℕ) (q : List.Vector Bool d) (w : List Bool) :
    ((machine d).evalFrom q w).val = (w.reverse ++ q.val).take d := by
  induction w generalizing q with
  | nil => simp [List.take_of_length_le (Nat.le_of_eq q.property)]
  | cons a w ih =>
    rw [DFA.evalFrom_cons, ih]
    change (w.reverse ++ (a :: q.val).take d).take d = _
    simp only [List.reverse_cons, List.append_assoc, List.singleton_append]
    rw [List.take_append, List.take_append, List.take_take, Nat.min_eq_left (Nat.sub_le ..)]

theorem threshold (d : ℕ) :
    (∃ w, (machine d).IsSynchronizingWord w ∧ w.length = d) ∧
    (∀ w, (machine d).IsSynchronizingWord w → d ≤ w.length) := by
  constructor
  · refine ⟨List.replicate d false, ⟨fill d false, ?_⟩, by simp⟩
    intro q
    apply Subtype.ext
    rw [evaluate, List.take_append_of_le_length (by simp)]
    simp [fill]
  · intro w hw
    obtain ⟨p, hp⟩ := hw
    have eq : ((machine d).evalFrom (fill d false) w).val =
        ((machine d).evalFrom (fill d true) w).val :=
      congrArg Subtype.val ((hp (fill d false)).trans (hp (fill d true)).symm)
    rw [evaluate, evaluate] at eq
    simp only [List.take_append, List.length_reverse, fill, List.take_replicate,
      Nat.min_eq_left (Nat.sub_le ..), List.append_cancel_left_eq] at eq
    by_contra! short
    obtain ⟨n, hn⟩ := Nat.exists_eq_succ_of_ne_zero (show d - w.length ≠ 0 by omega)
    simp [hn, List.replicate_succ] at eq

/-- On the shift register the binary-prefix upper bound is sharp. -/
theorem exponential_rows (d : ℕ) {rows : List (Row (List.Vector Bool d))}
    (valid : Valid (machine d) rows) {r : Row (List.Vector Bool d)}
    (hr : r ∈ rows) (big : d ≤ r.2) : 2^d - 1 ≤ rows.length := by
  classical
  have witnesses (x : History d) : ∃ t ∈ rows,
      t.2 = d - x.1.val ∧ ∀ q ∈ t.1, q.val.take x.1.val = List.ofFn x.2 := by
    let w := (List.ofFn x.2).reverse
    have len : w.length = x.1.val := by simp [w]
    have short := x.1.isLt
    obtain ⟨t, ht, himage, hweight⟩ := row_after _ valid w hr (by omega)
    let u := List.replicate (d - x.1.val) false
    have total : (w ++ u).length = d := by simp [u, len]
    have revLen : (w ++ u).reverse.length = d := List.length_reverse.trans total
    have merged (q : List.Vector Bool d) :
        ((machine d).evalFrom q (w ++ u)).val = (w ++ u).reverse := by
      rw [evaluate, List.take_append_of_le_length (Nat.le_of_eq revLen.symm)]
      exact List.take_of_length_le (Nat.le_of_eq revLen)
    have tail : ∀ q ∈ t.1, (machine d).evalFrom q u =
        (machine d).evalFrom (fill d false) (w ++ u) := by
      intro q hq
      obtain ⟨s, _, rfl⟩ := Finset.mem_image.mp (himage hq)
      rw [← DFA.evalFrom_of_append]
      exact Subtype.ext ((merged s).trans (merged _).symm)
    have upper := (bounds _ valid u ht tail).1
    simp only [u, List.length_replicate] at upper
    refine ⟨t, ht, by omega, ?_⟩
    intro q hq
    obtain ⟨s, _, rfl⟩ := Finset.mem_image.mp (himage hq)
    rw [evaluate, List.take_take, Nat.min_eq_left (Nat.le_of_lt short)]
    simp [w]
  choose t ht level hprefix using witnesses
  have inj : Function.Injective t := by
    rintro ⟨i, x⟩ ⟨j, y⟩ eq
    have levels := (level ⟨i, x⟩).symm.trans ((congrArg Prod.snd eq).trans (level ⟨j, y⟩))
    change d - i.val = d - j.val at levels
    have same : i = j := Fin.ext (by have := i.isLt; have := j.isLt; omega)
    subst j
    obtain ⟨q, hq, _, _, _⟩ := Finset.one_lt_card.mp (valid _ (ht ⟨i, x⟩)).1
    have xy := List.ofFn_injective ((hprefix ⟨i, x⟩ q hq).symm.trans
      (hprefix ⟨i, y⟩ q (eq ▸ hq)))
    cases xy
    rfl
  have sub : Finset.univ.image t ⊆ rows.toFinset := by
    intro z hz
    obtain ⟨x, _, rfl⟩ := Finset.mem_image.mp hz
    exact List.mem_toFinset.mpr (ht x)
  simpa only [Finset.card_image_of_injective _ inj, Finset.card_univ, history_card] using
    (Finset.card_le_card sub).trans rows.toFinset_card_le

theorem exact_minimum (d : ℕ) (positive : 0 < d) :
    IsLeast {size : ℕ | ∃ rows : List (Row (List.Vector Bool d)),
      Valid (machine d) rows ∧ (∃ r ∈ rows, d ≤ r.2) ∧ rows.length = size} (2^d - 1) := by
  obtain ⟨rows, h, ⟨r, hr, hw⟩, count⟩ :=
    binary_upper (machine d) d positive (threshold d).2
  refine ⟨⟨rows, h, ⟨r, hr, hw.ge⟩, count⟩, ?_⟩
  rintro _ ⟨other, valid, ⟨t, ht, weight⟩, rfl⟩
  exact exponential_rows d valid ht weight

end ShiftRegister
end ResetCertificate

#print axioms ResetCertificate.ShiftRegister.threshold
#print axioms ResetCertificate.binary_upper
#print axioms ResetCertificate.ShiftRegister.exponential_rows
#print axioms ResetCertificate.ShiftRegister.exact_minimum
