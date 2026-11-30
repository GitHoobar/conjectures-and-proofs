import FormalConjecturesForMathlib.Computability.DFA
import Mathlib.Data.Finset.Card
import Mathlib.Data.Fintype.Powerset
import Mathlib.Data.Nat.Find

namespace ResetCertificate

variable {α σ : Type*} [DecidableEq σ]

/-- A row lists a set of possible states and a lower bound on the number of
inputs needed to send those states to one state. -/
abbrev Row (σ : Type*) := Finset σ × ℕ

def Valid (M : DFA α σ) (rows : List (Row σ)) : Prop :=
  ∀ r ∈ rows, 1 < r.1.card ∧
    (1 < r.2 → ∀ a : α, ∃ t ∈ rows,
      t.1 ⊆ r.1.image (fun q => M.step q a) ∧ r.2 ≤ t.2 + 1)

theorem bounds (M : DFA α σ) {rows : List (Row σ)} (h : Valid M rows)
    (w : List α) {r : Row σ} (hr : r ∈ rows) {p : σ}
    (reset : ∀ q ∈ r.1, M.evalFrom q w = p) :
    r.2 ≤ w.length ∧ (∀ k, 0 < k → k ≤ r.2 → ∃ t ∈ rows, t.2 = k) := by
  induction w generalizing r with
  | nil =>
    obtain ⟨x, hx, y, hy, hxy⟩ := Finset.one_lt_card.mp (h r hr).1
    exact (hxy ((reset x hx).trans (reset y hy).symm)).elim
  | cons a w ih =>
    by_cases big : 1 < r.2
    · obtain ⟨t, ht, himage, hweight⟩ := (h r hr).2 big a
      have tail : ∀ q ∈ t.1, M.evalFrom q w = p := by
        intro q hq
        obtain ⟨x, hx, rfl⟩ := Finset.mem_image.mp (himage hq)
        exact reset x hx
      obtain ⟨hlen, hlevels⟩ := ih ht tail
      refine ⟨hweight.trans (Nat.add_le_add_right hlen 1), ?_⟩
      intro k hk hkr
      by_cases eq : k = r.2
      · exact ⟨r, hr, eq.symm⟩
      · exact hlevels k hk (by omega)
    · refine ⟨(Nat.le_of_not_gt big).trans (Nat.succ_le_succ (Nat.zero_le _)), ?_⟩
      intro k hk hkr
      exact ⟨r, hr, by omega⟩

theorem reset_length_bound (M : DFA α σ) {rows : List (Row σ)} (h : Valid M rows)
    {r : Row σ} (hr : r ∈ rows) {w : List α} (hw : M.IsSynchronizingWord w) :
    r.2 ≤ w.length := by
  obtain ⟨p, hp⟩ := hw
  exact (bounds M h w hr (fun q _ => hp q)).1

/-- A synchronizing machine needs at least d certificate rows to certify d steps. -/
theorem row_count_bound (M : DFA α σ) {rows : List (Row σ)} (h : Valid M rows)
    {r : Row σ} (hr : r ∈ rows) (sync : M.IsSynchronizing) : r.2 ≤ rows.length := by
  obtain ⟨w, p, hp⟩ := sync
  have levels := (bounds M h w hr (fun q _ => hp q)).2
  let weights := rows.map (fun t => t.2.pred)
  have cover : Finset.range r.2 ⊆ weights.toFinset := by
    intro k hk
    obtain ⟨t, ht, hval⟩ := levels (k + 1) (Nat.succ_pos _) (Finset.mem_range.mp hk)
    exact List.mem_toFinset.mpr (List.mem_map.mpr ⟨t, ht, by simp [hval]⟩)
  simpa [weights] using (Finset.card_le_card cover).trans weights.toFinset_card_le

/-- Every positive true lower bound on a finite synchronizing machine admits
a finite certificate, even if its alphabet is infinite. -/
theorem certificate_iff [Fintype σ] (M : DFA α σ) (sync : M.IsSynchronizing)
    (k : ℕ) (hk : 0 < k) :
    (∀ w : List α, M.IsSynchronizingWord w → k ≤ w.length) ↔
    ∃ rows, Valid M rows ∧ ∃ r ∈ rows, k ≤ r.2 := by
  classical
  constructor
  · intro lower
    let resets := fun (S : Finset σ) (w : List α) =>
      ∃ p : σ, ∀ q ∈ S, M.evalFrom q w = p
    have minima (S : Finset σ) : ∃ d : ℕ,
        (∃ w : List α, w.length = d ∧ resets S w) ∧
        (∀ w : List α, resets S w → d ≤ w.length) := by
      obtain ⟨u, p, hu⟩ := sync
      have ex : ∃ j : ℕ, ∃ w : List α, w.length = j ∧ resets S w :=
        ⟨u.length, u, rfl, p, fun x _ => hu x⟩
      exact ⟨Nat.find ex, Nat.find_spec ex, fun w hw => Nat.find_min' ex ⟨w, rfl, hw⟩⟩
    choose d witness least using minima
    have nontrivial (S : Finset σ) (pos : 0 < d S) : 1 < S.card := by
      by_contra! small
      have emptyResets : resets S [] := by
        by_cases ne : S.Nonempty
        · obtain ⟨s, hs⟩ := ne
          exact ⟨s, fun q hq => Finset.card_le_one.mp small q hq s hs⟩
        · exact ⟨M.start, fun q hq => (ne ⟨q, hq⟩).elim⟩
      exact (Nat.not_le_of_gt pos) (least S [] emptyResets)
    let sets := Finset.univ.filter (fun S : Finset σ => 1 < S.card)
    let rows := sets.toList.map (fun S => (S, d S))
    have listed (S : Finset σ) (hs : 1 < S.card) : (S, d S) ∈ rows := by
      exact List.mem_map.mpr ⟨S, Finset.mem_toList.mpr (Finset.mem_filter.mpr
        ⟨Finset.mem_univ _, hs⟩), rfl⟩
    have valid : Valid M rows := by
      intro r hr
      obtain ⟨S, hs, rfl⟩ := List.mem_map.mp hr
      refine ⟨(Finset.mem_filter.mp (Finset.mem_toList.mp hs)).2, ?_⟩
      intro big a
      let T := S.image (fun q => M.step q a)
      obtain ⟨w, hw, p, hp⟩ := witness T
      have step : d S ≤ d T + 1 := by
        have reset : resets S (a :: w) :=
          ⟨p, fun q hq => hp _ (Finset.mem_image_of_mem _ hq)⟩
        simpa [hw] using least S (a :: w) reset
      have positive : 0 < d T := by
        change 1 < d S at big
        omega
      exact ⟨(T, d T), listed T (nontrivial T positive), Finset.Subset.rfl, step⟩
    obtain ⟨w, hw, p, hp⟩ := witness Finset.univ
    have full : k ≤ d Finset.univ := hw ▸ lower w ⟨p, fun q => hp q (Finset.mem_univ _)⟩
    exact ⟨rows, valid, (_, _), listed _ (nontrivial _ (hk.trans_le full)), full⟩
  · rintro ⟨rows, valid, r, hr, hweight⟩ w hw
    exact hweight.trans (reset_length_bound M valid hr hw)

namespace Example

-- Černý's four-state machine. False rotates the states, true sends 3 to 0.
def machine : DFA Bool (Fin 4) where
  step q b := if b then (if q = 3 then 0 else q) else q + 1
  start := 0
  accept := ∅

def rows : List (Row (Fin 4)) :=
  [({0, 3}, 1), ({2, 3}, 2), ({1, 2}, 3), ({0, 1}, 4),
   ({1, 3}, 5), ({0, 2}, 6), ({1, 2, 3}, 7), ({0, 1, 2}, 8),
   ({0, 1, 2, 3}, 9)]

theorem rows_valid : Valid machine rows := by
  unfold Valid
  decide

theorem exact_threshold :
    (∃ w : List Bool, machine.IsSynchronizingWord w ∧ w.length = 9) ∧
    (∀ w : List Bool, machine.IsSynchronizingWord w → 9 ≤ w.length) := by
  constructor
  · refine ⟨[true, false, false, false, true, false, false, false, true], ?_, rfl⟩
    exact ⟨0, by decide⟩
  · intro w hw
    exact reset_length_bound machine rows_valid
      (r := (({0, 1, 2, 3} : Finset (Fin 4)), 9)) (by decide) hw

end Example

namespace TwoPress

abbrev Button (m : ℕ) := Fin (m + 2)
abbrev State (m : ℕ) := Button m × Bool

def machine (m : ℕ) : DFA (Button m) (State m) where
  step q a := (a, decide (q.1.val ≠ 0))
  start := (0, false)
  accept := ∅

def fibre {m : ℕ} (a : Button m) : Finset (State m) := {(a, false), (a, true)}

def table (m : ℕ) : List (Row (State m)) :=
  (Finset.univ, 2) :: (List.finRange (m + 2)).map (fun a => (fibre a, 1))

theorem table_valid (m : ℕ) : Valid (machine m) (table m) := by
  intro r hr
  rcases List.mem_cons.mp hr with rfl | htail
  · constructor
    · exact Finset.one_lt_card.mpr ⟨(0, false), Finset.mem_univ _,
        (0, true), Finset.mem_univ _, by simp⟩
    · intro _ a
      refine ⟨(fibre a, 1), List.mem_cons_of_mem _ (List.mem_map.mpr
        ⟨a, List.mem_finRange a, rfl⟩), ?_, Nat.le_refl 2⟩
      intro q hq
      simp only [fibre, Finset.mem_insert, Finset.mem_singleton] at hq
      rcases hq with rfl | rfl
      · exact Finset.mem_image.mpr ⟨(0, false), Finset.mem_univ _, by simp [machine]⟩
      · exact Finset.mem_image.mpr ⟨(1, false), Finset.mem_univ _, by simp [machine]⟩
  · obtain ⟨a, _, rfl⟩ := List.mem_map.mp htail
    exact ⟨Finset.one_lt_card.mpr ⟨(a, false), by simp [fibre], (a, true),
      by simp [fibre], by simp⟩, fun impossible => (Nat.lt_irrefl 1 impossible).elim⟩

theorem threshold_two (m : ℕ) :
    (∃ w : List (Button m), (machine m).IsSynchronizingWord w ∧ w.length = 2) ∧
    (∀ w : List (Button m), (machine m).IsSynchronizingWord w → 2 ≤ w.length) := by
  refine ⟨⟨[0, 0], ⟨(0, false), fun _ => rfl⟩, rfl⟩, ?_⟩
  intro w hw
  exact reset_length_bound _ (table_valid m) (r := (Finset.univ, 2))
    (List.mem_cons_self ..) hw

theorem minimum_rows (m : ℕ) {rows : List (Row (State m))}
    (h : Valid (machine m) rows) {r : Row (State m)} (hr : r ∈ rows) (big : 1 < r.2) :
    m + 3 ≤ rows.length := by
  classical
  have successors (a : Button m) : ∃ t ∈ rows,
      t.2 ≤ 1 ∧ ∀ q ∈ t.1, q.1 = a := by
    obtain ⟨t, ht, himage, _⟩ := (h r hr).2 big a
    have tag : ∀ q ∈ t.1, q.1 = a := by
      intro q hq
      obtain ⟨x, _, rfl⟩ := Finset.mem_image.mp (himage hq)
      rfl
    refine ⟨t, ht, ?_, tag⟩
    apply (bounds (machine m) h [0] ht (p := (0, decide (a.val ≠ 0))) ?_).1
    intro q hq
    change (0, decide (q.1.val ≠ 0)) = _
    rw [tag q hq]
  choose t ht hsmall htag using successors
  have inj : Function.Injective t := by
    intro a b eq
    obtain ⟨q, hq, _, _, _⟩ := Finset.one_lt_card.mp (h _ (ht a)).1
    exact (htag a q hq).symm.trans (htag b q (eq ▸ hq))
  let images := Finset.univ.image t
  have outside : r ∉ images := by
    intro hin
    obtain ⟨a, _, ha⟩ := Finset.mem_image.mp hin
    exact (Nat.not_le_of_gt big) (ha ▸ hsmall a)
  have sub : insert r images ⊆ rows.toFinset := by
    intro q hq
    rcases Finset.mem_insert.mp hq with rfl | hin
    · exact List.mem_toFinset.mpr hr
    · obtain ⟨a, _, rfl⟩ := Finset.mem_image.mp hin
      exact List.mem_toFinset.mpr (ht a)
  have card : images.card = m + 2 := by
    simp [images, Finset.card_image_of_injective _ inj, Button]
  have bound := (Finset.card_le_card sub).trans rows.toFinset_card_le
  simpa [Finset.card_insert_of_notMem outside, card] using bound

theorem table_size (m : ℕ) : (table m).length = m + 3 := by
  simp [table]

end TwoPress
end ResetCertificate

#print axioms ResetCertificate.reset_length_bound
#print axioms ResetCertificate.row_count_bound
#print axioms ResetCertificate.certificate_iff
#print axioms ResetCertificate.Example.exact_threshold
#print axioms ResetCertificate.TwoPress.threshold_two
#print axioms ResetCertificate.TwoPress.minimum_rows
#print axioms ResetCertificate.TwoPress.table_size
