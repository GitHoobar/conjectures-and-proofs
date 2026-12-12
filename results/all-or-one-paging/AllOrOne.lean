import Mathlib.Tactic
import Mathlib.Algebra.Order.Archimedean.Real.Basic

/- The optimal deterministic competitive ratio for All-or-One Paging.
GitHoobar, with OpenAI Codex. See the adjacent README for the argument,
prior work and scope. The statement is Optimal.exactRatio at the end.
Paging.Schedule and Paging.Algorithm specify the empty-start model. -/

set_option autoImplicit false

namespace AllOrOne
open Function
abbrev Cache (k : ℕ) := Fin k → ℕ

structure Request (k : ℕ) where
  page : ℕ
  slot : Option (Fin k)

variable {k : ℕ} {M : Type}
def Serves (a : Cache k) (r : Request k) : Prop :=
  ∃ i, (r.slot = none ∨ r.slot = some i) ∧ a i = r.page

structure Policy (k : ℕ) (M : Type) where
  view : M → Cache k
  step : M → Request k → M
  lazyMiss : ∀ s r, ¬ Serves (view s) r →
    ∃ i, (r.slot = none ∨ r.slot = some i) ∧ view (step s r) = update (view s) i r.page

variable (g : Policy k M)

/-- Offline holds y fixed. With freeOnly true all requests permit any slot. -/
inductive Play (freeOnly : Bool) (y : Cache k) : M → ℕ → M → Prop
  | nil (s) : Play freeOnly y s 0 s
  | cons {s t r n} : ¬ Serves (g.view s) r → Serves y r →
      (freeOnly = true → r.slot = none) →
      Play freeOnly y (g.step s r) n t → Play freeOnly y s (n+1) t

def Safe (s : M) (y : Cache k) (b : ℕ) :=
  ∀ n t, Play g false y s n t → n ≤ b

private theorem spend {s : M} {y : Cache k} {b : ℕ} {r : Request k}
    (ok : Safe g s y b) (miss : ¬Serves (g.view s) r) (hit : Serves y r) :
    0 < b ∧ Safe g (g.step s r) y (b-1) := by
  constructor
  · exact ok _ _ (.cons miss hit (by simp) (.nil _))
  · intro n t run
    have := ok _ _ (.cons miss hit (by simp) run)
    omega

private theorem pin {s : M} {i : Fin k} {x : ℕ}
    (h : g.view s i ≠ x) :
    ¬Serves (g.view s) ⟨x,some i⟩ ∧
      g.view (g.step s ⟨x,some i⟩) = update (g.view s) i x := by
  have miss : ¬Serves (g.view s) ⟨x,some i⟩ := by simp [Serves,h]
  obtain ⟨j,hj,eq⟩ := g.lazyMiss _ _ miss
  simp at hj
  subst j
  exact ⟨miss,eq⟩

private theorem probe {s : M} {p : ℕ} (absent : ∀ i, g.view s i ≠ p) :
    ¬Serves (g.view s) ⟨p,none⟩ ∧
      ∃ i, g.view (g.step s ⟨p,none⟩) = update (g.view s) i p := by
  have miss : ¬Serves (g.view s) ⟨p,none⟩ := by simp [Serves,absent]
  obtain ⟨i,_,eq⟩ := g.lazyMiss _ _ miss
  exact ⟨miss,i,eq⟩

/-- One hidden replacement. Even when the current online cache is arbitrary
apart from omitting p, m possible destinations require 2m−1 moves. -/
theorem need (a : Cache k) (p : ℕ) (fresh : ∀ i, a i ≠ p)
    (s : M) (absent : ∀ i, g.view s i ≠ p) (S : Finset (Fin k)) (b : ℕ)
    (ok : ∀ j ∈ S, Safe g s (update a j p) b) :
    2*S.card ≤ b+1 := by
  induction b using Nat.strong_induction_on generalizing s S with
  | h b ih =>
    by_cases empty : S = ∅
    · simp [empty]
    obtain ⟨miss,i,eq⟩ := probe g absent
    have paid (j) (mem : j ∈ S) := spend g (ok j mem) miss
      (show Serves (update a j p) ⟨p,none⟩ from ⟨j,Or.inl rfl,by simp⟩)
    obtain ⟨j,jmem⟩ := Finset.nonempty_iff_ne_empty.mpr empty
    have one := (paid j jmem).1
    by_cases small : S.card ≤ 1
    · omega
    have size : S.card ≤ (S.erase i).card + 1 := by
      by_cases mem : i ∈ S
      · rw [Finset.card_erase_of_mem mem]; omega
      · rw [Finset.erase_eq_of_notMem mem]; omega
    let v := g.step s ⟨p,none⟩
    obtain ⟨pmiss,back⟩ := pin g (s := v) (i := i) (x := a i)
      (by dsimp [v]; rw [eq,update_self]; exact (fresh i).symm)
    have paid2 (j) (mem : j ∈ S.erase i) := spend g
      (paid j (Finset.mem_erase.mp mem).2).2 pmiss
      (show Serves (update a j p) ⟨a i,some i⟩ from
        ⟨i,Or.inr rfl,update_of_ne (Finset.mem_erase.mp mem).1.symm _ _⟩)
    obtain ⟨l,lmem⟩ := Finset.card_pos.mp (show 0 < (S.erase i).card by omega)
    have two := (paid2 l lmem).1
    have again : ∀ u, g.view (g.step v ⟨a i,some i⟩) u ≠ p := by
      intro u
      rw [back]
      dsimp [v]
      rw [eq, update_idem]
      by_cases e : u = i
      · subst u; simpa using fresh i
      · rw [update_of_ne e]; exact absent u
    have bound := ih (b-1-1) (by omega) _ again (S.erase i) (fun j mem => (paid2 j mem).2)
    omega

#print axioms need

theorem replaced {a : Cache k} {p : ℕ} (inj : Injective a)
    (fresh : ∀ i, a i ≠ p) (j : Fin k) :
    Injective (update a j p) ∧ ∀ i, update a j p i ≠ a j := by
  constructor
  · intro u v e
    by_cases uj : u = j <;> by_cases vj : v = j
    · exact uj.trans vj.symm
    · rw [uj,update_self,update_of_ne vj] at e; exact (fresh v e.symm).elim
    · rw [vj,update_self,update_of_ne uj] at e; exact (fresh u e).elim
    · rw [update_of_ne uj,update_of_ne vj] at e; exact inj e
  · intro i
    by_cases eq : i = j
    · rw [eq,update_self]; exact (fresh j).symm
    · rw [update_of_ne eq]; exact fun e => eq (inj e)

end AllOrOne

namespace AllOrOne.Trial
variable {k : ℕ}

def dist (a b : Cache k) : ℕ := ∑ i, if a i = b i then 0 else 1

theorem atMost (a b : Cache k) : dist a b ≤ k := by
  calc
    _ ≤ ∑ _i : Fin k, (1:ℕ) := by
      apply Finset.sum_le_sum; intro i _; split <;> decide
    _ = k := by simp

theorem triangle (a b c : Cache k) : dist a c ≤ dist a b + dist b c := by
  unfold dist
  rw [← Finset.sum_add_distrib]
  apply Finset.sum_le_sum
  intro i _
  split_ifs <;> first | decide | grind

/-- The comparator can change any slots, paying one for each changed page.
The two caches start full, as in the uniform server model. -/
inductive Run : Cache k → List (Request k) → ℕ → Prop
  | nil (a) : Run a [] 0
  | step {a b r rs n} : Serves b r → Run b rs n → Run a (r::rs) (dist a b+n)

end AllOrOne.Trial

namespace AllOrOne
open Trial Function
variable {k : ℕ} {M : Type} (g : Policy k M)

/-- Direct online movement cost, including any moves on hits. -/
def cost (s : M) : List (Request k) → ℕ
  | [] => 0
  | r::rs => Trial.dist (g.view s) (g.view (g.step s r)) + cost (g.step s r) rs

theorem single {a : Cache k} {i : Fin k} {p : ℕ} (h : a i ≠ p) :
    Trial.dist a (update a i p) = 1 := by
  unfold Trial.dist
  rw [Finset.sum_eq_single i]
  · simp [h]
  · intro j _ ne; simp [update_of_ne ne]
  · simp

theorem transfer {a b : Cache k} {xs c} (run : Run b xs c) :
    ∃ d, Run a xs d ∧ d ≤ Trial.dist a b + c := by
  cases run with
  | nil => exact ⟨0,.nil _,by omega⟩
  | @step _ u r rs n hit suffix =>
    refine ⟨_,.step hit suffix,?_⟩
    have := triangle a b u
    omega

end AllOrOne

namespace AllOrOne.Provenance
open Function Trial
variable {k : ℕ}

/-- Run with its endpoint retained, permitting arbitrary simultaneous changes. -/
inductive Ends : Cache k → List (Request k) → ℕ → Cache k → Prop
  | nil (a) : Ends a [] 0 a
  | step {a b z r rs n} : Serves b r → Ends b rs n z →
      Ends a (r::rs) (Trial.dist a b+n) z

variable {a b y z : Cache k} {n : ℕ} {xs : List (Request k)}

theorem forget (e : Ends a xs n z) : Run a xs n := by
  induction e with
  | nil => exact .nil _
  | step hit _ ih => exact .step hit ih

end AllOrOne.Provenance

namespace AllOrOne.Mirror
open Function Trial Provenance
variable {k : ℕ} {M : Type} {g : Policy k M} {s : M} {a y z : Cache k}
    {p n m : ℕ} {i j l : Fin k} {xs ys : List (Request k)}

theorem splitPath (xs : List (Request k)) (path : Ends a (xs++ys) n z) :
    ∃ b q r, Ends a xs q b ∧ Ends b ys r z ∧ q+r = n := by
  induction xs generalizing a n with
  | nil => exact ⟨a,0,n,.nil _,path,by simp⟩
  | cons h xs ih =>
    rw [List.cons_append] at path
    cases path with
    | step ok rest =>
      obtain ⟨b,q,r,one,two,total⟩ := ih rest
      exact ⟨b,_,r,.step ok one,two,by omega⟩

theorem distLe (path : Ends a xs n z) : Trial.dist a z ≤ n := by
  induction path with
  | nil => simp [Trial.dist]
  | @step a b z r rs n _ _ ih => exact (triangle a b z).trans (by omega)

theorem low (h : a i ≠ z i) : 1 ≤ Trial.dist a z := by
  have one := Finset.single_le_sum (f := fun j => if a j = z j then 0 else (1:ℕ))
    (fun _ _ => Nat.zero_le _) (Finset.mem_univ i)
  simpa [h,Trial.dist] using one

theorem still (path : Ends a xs n z) (zero : n = 0) :
    z = a ∧ ∀ r ∈ xs, Serves a r := by
  induction path with
  | nil => simp
  | @step a b z r rs n ok rest ih =>
    have ab : a = b := by
      funext i
      by_contra ne
      have := low ne
      omega
    subst b
    obtain ⟨eq,all⟩ := ih (by omega)
    exact ⟨eq,by simpa using And.intro ok all⟩

theorem other (d : Trial.dist a z ≤ 1) (diff : a i ≠ z i) (ji : j ≠ i) :
    a j = z j := by
  by_contra bad
  let f := fun h => if a h = z h then 0 else (1:ℕ)
  have two := Finset.sum_le_sum_of_subset_of_nonneg
    (f := f) (Finset.subset_univ ({j,i} : Finset (Fin k))) (fun _ _ _ => Nat.zero_le _)
  have := two.trans d
  simp [f,ji,bad,diff] at this

theorem glue (path : Ends a xs n y) (run : Run y ys m) : Run a (xs++ys) (n+m) := by
  induction path with
  | nil => simpa using run
  | step hit _ ih =>
    rw [List.cons_append,Nat.add_assoc]
    exact .step hit (ih run)

def Opt (a : Cache k) (rs : List (Request k)) (n : ℕ) :=
  Run a rs n ∧ ∀ d, Run a rs d → n ≤ d

theorem endpoint (path : Run a xs n) : ∃ y, Ends a xs n y := by
  induction path with
  | nil => exact ⟨_,.nil _⟩
  | step ok _ ih =>
    obtain ⟨y,pth⟩ := ih
    exact ⟨y,.step ok pth⟩

end AllOrOne.Mirror

namespace AllOrOne.Lookahead
open Function Trial Mirror Provenance
variable {k : ℕ} {a v : Cache k} {xs : List (Request k)} {n h b : ℕ}

theorem nextOpt (hk : 0 < k) (opt : Opt a xs n) (r : Request k) :
    ∃ m, Opt a (xs++[r]) m ∧ n ≤ m ∧ m ≤ n+1 := by
  classical
  obtain ⟨y,path⟩ := endpoint opt.1
  have le (d) (run : Run a (xs++[r]) d) : n ≤ d := by
    obtain ⟨_,e⟩ := endpoint run
    obtain ⟨_,q,t,u,_,sum⟩ := splitPath _ e
    exact (opt.2 q (forget u)).trans (by omega)
  by_cases ok : Run a (xs++[r]) n
  · exact ⟨n,⟨ok,le⟩,le_rfl,by omega⟩
  have miss : ¬Serves y r := by
    intro hit
    apply ok
    simpa [Trial.dist] using glue path (.step hit (.nil y))
  let i : Fin k := r.slot.getD ⟨0,hk⟩
  have loc : r.slot = none ∨ r.slot = some i := by cases e : r.slot <;> simp [i,e]
  have served : Serves (update y i r.page) r := ⟨i,loc,by simp⟩
  have pay := single (a := y) (i := i) (p := r.page) (fun e => miss ⟨i,loc,e⟩)
  refine ⟨n+1,⟨?_,?_⟩,by omega,le_rfl⟩
  · simpa [pay] using glue path (.step served (.nil _))
  · intro d run
    have := le d run
    by_contra! small
    exact ok (by rwa [show n = d by omega])

end AllOrOne.Lookahead

namespace AllOrOne.Rise
open Function Trial Mirror Provenance Lookahead
variable {k : ℕ} {a v : Cache k} {xs rs : List (Request k)}
  {n b d h : ℕ} {r : Request k}

theorem skip (run : Run a (xs++r::rs) d) :
    ∃ q, Run a (xs++rs) q ∧ q ≤ d := by
  obtain ⟨_,path⟩ := endpoint run
  obtain ⟨y,_,_,first,tail,total⟩ := splitPath xs path
  cases tail with
  | step _ rest =>
    obtain ⟨q,ok,le⟩ := transfer (a := y) (forget rest)
    exact ⟨_,glue first ok,by omega⟩

end AllOrOne.Rise

namespace AllOrOne.Credit
open Function Trial Mirror Provenance Lookahead
variable {k n b d h c : ℕ} {a v y z : Cache k} {r : Request k} {i : Fin k}
    {xs rs : List (Request k)} {M : Type} {g : Policy k M} {s : M}

theorem paidCopy (bad : v i ≠ y i) :
    1 + Trial.dist (update v i (y i)) y = Trial.dist v y := by
  rw [← single bad]
  unfold Trial.dist
  rw [← Finset.sum_add_distrib]
  apply Finset.sum_congr rfl
  intro x _
  by_cases xi : x = i
  · simp [xi,bad]
  · simp [xi]

theorem lockstep (v y : Cache k) (i : Fin k) (p : ℕ) :
    Trial.dist (update v i p) (update y i p) ≤ Trial.dist v y := by
  unfold Trial.dist
  apply Finset.sum_le_sum
  intro x _
  by_cases xi : x = i
  · simp [xi]
  · simp [xi]

theorem served (path : Ends a (xs++[r]) n y) : Serves y r := by
  obtain ⟨_,_,_,_,tail,_⟩ := splitPath xs path
  cases tail with
  | step hit rest => cases rest; exact hit

end AllOrOne.Credit

namespace AllOrOne.Ordered
open Function Trial Mirror Provenance Lookahead Credit
variable {k p : ℕ} {a y v z : Cache k} {r : Request k} {i j t : Fin k}
    {U : Finset (Fin k)} {f : ℕ → ℕ}

/-- Outside U all slots are fixed. Distinctness applies to the entire target. -/
structure Fixed (a : Cache k) (U : Finset (Fin k)) (y : Cache k) : Prop where
  inj : Injective y
  lock : ∀ j, j ∉ U → y j = a j

def Perm (a : Cache k) (U : Finset (Fin k)) (y : Cache k) :=
  Fixed a U y ∧ ∀ j, ∃ t, a t = y j

/-- Either a permutation, or replace one page by p. In the latter case
all pages earlier than the omitted page are still in their original slots. -/
structure Family (a : Cache k) (U : Finset (Fin k)) (p : ℕ) (f : ℕ → ℕ)
    (y : Cache k) : Prop extends Fixed a U y where
  alphabet : ∀ j, y j = p ∨ ∃ t, a t = y j
  prefixOk : ∀ i, (∀ x, y x ≠ a i) → ∀ j ∈ U, f (a j) < f (a i) → y j = a j

structure Base (a : Cache k) (U : Finset (Fin k)) (p : ℕ) (f : ℕ → ℕ) : Prop where
  inj : Injective a
  fresh : ∀ i, a i ≠ p
  order : Injective f

def First (a : Cache k) (U : Finset (Fin k)) (f : ℕ → ℕ) (i : Fin k) :=
  i ∈ U ∧ ∀ j ∈ U, j ≠ i → f (a i) < f (a j)

def Keeps (a : Cache k) (i : Fin k) (y : Cache k) :=
  (∃ j, y j = a i) → y i = a i

/-- Four modes for virtual caches. A test has substituted the spare
into the first slot. A permutation has no spare. -/
inductive Room (k : ℕ) where
  | start (a : Cache k) (U : Finset (Fin k)) (p : ℕ) (f : ℕ → ℕ)
      (good : Base a U p f)
  | test (a : Cache k) (U : Finset (Fin k)) (p : ℕ) (f : ℕ → ℕ) (i : Fin k)
      (good : Base a U p f) (first : First a U f i) (big : 2 ≤ U.card)
  | tail (a : Cache k) (U : Finset (Fin k)) (small : U.card ≤ 1)
  | perm (a : Cache k) (U : Finset (Fin k)) (inj : Injective a)

def view : Room k → Cache k
  | .start a _ _ _ _ => a
  | .test a _ p _ i _ _ _ => update a i p
  | .tail a _ _ => a
  | .perm a _ _ => a

def budget : Room k → ℕ
  | .start _ U _ _ _ => 2*U.card-1
  | .test _ U _ _ _ _ _ _ => 2*U.card-2
  | .tail _ U _ => U.card
  | .perm _ U _ => 2*U.card-2

def accepts : Room k → Cache k → Prop
  | .start a U p f _, y => Family a U p f y
  | .test a U p f i _ _ _, y => Family a U p f y ∧ Keeps a i y
  | .tail a U _, y => Fixed a U y
  | .perm a U _, y => Perm a U y

def slots : Room k → Finset (Fin k)
  | .start _ U _ _ _ => U
  | .test _ U _ _ _ _ _ _ => U
  | .tail _ U _ => U
  | .perm _ U _ => U

private theorem lastErase (mi : i ∈ U) (small : U.card ≤ 1) : ∅ = U.erase i := by
  symm
  apply Finset.card_eq_zero.mp
  rw [Finset.card_erase_of_mem mi]
  omega

def Move (s : Room k) (r : Request k) (w : Room k) :=
  (∃ i, (r.slot = none ∨ r.slot = some i) ∧ view w i = r.page ∧
    (slots w = slots s ∨ slots w = (slots s).erase i)) ∧
    (∀ y, accepts s y → Serves y r → accepts w y) ∧
    Trial.dist (view s) (view w) + budget w ≤ budget s

private theorem reverseDist (a v : Cache k) : Trial.dist a v = Trial.dist v a := by
  unfold Trial.dist
  apply Finset.sum_congr rfl
  intro i _
  simp [eq_comm]

private theorem atTwo (same : ∀ x, x ≠ j → x ≠ t → a x = v x) : Trial.dist a v ≤ 2 := by
  let D : Finset (Fin k) := {j,t}
  have subset : Finset.univ.filter (fun x => a x ≠ v x) ⊆ D := by
    intro x mx
    by_contra no
    obtain ⟨nj,nt⟩ : x ≠ j ∧ x ≠ t := by simpa [D] using no
    exact (Finset.mem_filter.mp mx).2 (same x nj nt)
  have low := Finset.card_le_card subset
  rw [Finset.card_eq_sum_ones,Finset.sum_filter] at low
  have high : D.card ≤ 2 := by
    by_cases jt : j = t <;> simp [D,jt]
  simpa [Trial.dist] using low.trans high

private theorem twoSlots (mj : j ∈ U) (mt : t ∈ U) (jt : j ≠ t) : 2 ≤ U.card := by
  have := Finset.card_le_card (show ({j,t} : Finset (Fin k)) ⊆ U by
    intro x m
    rcases Finset.mem_insert.mp m with rfl|e
    · exact mj
    · exact Finset.mem_singleton.mp e ▸ mt)
  simpa [jt] using this

private theorem active (h : Fixed a U y) (diff : a j ≠ y j) : j ∈ U := by
  by_contra no
  exact diff (h.lock j no).symm

private theorem partner (h : Fixed a U y) (pin : y j = a t) (jt : j ≠ t) : t ∈ U := by
  by_contra no
  exact jt (h.inj (pin.trans (h.lock t no).symm))

private theorem minSlot (B : Base a U p f) (ne : U.Nonempty) :
    ∃ i, First a U f i := by
  obtain ⟨i,mi,least⟩ := Finset.exists_min_image U (fun j => f (a j)) ne
  exact ⟨i,mi,fun j mj ji => lt_of_le_of_ne (least j mj)
    (fun e => ji (B.inj (B.order e)).symm)⟩

private theorem firstFixed (B : Base a U p f) (first : First a U f i)
    (h : Family a U p f y) (contains : ∃ j, y j = p) : Keeps a i y := by
  intro present
  have omitted : ∃ t, ∀ x, y x ≠ a t := by
    by_contra! all
    choose g good using all
    have inj : Injective g := by
      intro u w eq
      exact B.inj ((good u).symm.trans ((congrArg y eq).trans (good w)))
    obtain ⟨j,eq⟩ := contains
    obtain ⟨u,rfl⟩ := Finite.surjective_of_injective inj j
    exact B.fresh u ((good u).symm.trans eq)
  obtain ⟨t,gone⟩ := omitted
  have mt : t ∈ U := active h.toFixed (gone t).symm
  have ti : t ≠ i := by
    obtain ⟨j,eq⟩ := present
    rintro rfl
    exact gone j eq
  exact h.prefixOk t gone i first.1 (first.2 _ mt ti)

private theorem fixSwap (h : Fixed a U y) (key : y j = a t) (mt : t ∈ U) :
    Fixed (a ∘ Equiv.swap j t) (U.erase j) y := by
  refine ⟨h.inj,?_⟩
  intro x no
  by_cases xj : x = j
  · simp [xj,key]
  have out : x ∉ U := fun mem => no (Finset.mem_erase.mpr ⟨xj,mem⟩)
  have xt : x ≠ t := by rintro rfl; contradiction
  simpa [Equiv.swap_apply_def,xj,xt] using h.lock x out

private theorem swapFamily (B : Base a U p f) (h : Family a U p f y) (key : y j = a t)
    (jt : j ≠ t) (mt : t ∈ U) : Family (a ∘ Equiv.swap j t) (U.erase j) p f y := by
  refine ⟨fixSwap h.toFixed key mt,?_,?_⟩
  · intro x
    rcases h.alphabet x with eq|⟨u,eq⟩
    · exact Or.inl eq
    · exact Or.inr ⟨Equiv.swap j t u,by simp [eq]⟩
  · intro u gone x mx lt
    obtain ⟨xj,mem⟩ := Finset.mem_erase.mp mx
    have order : f (a (Equiv.swap j t x)) < f (a (Equiv.swap j t u)) := lt
    have old := h.prefixOk (Equiv.swap j t u) gone x mem
    by_cases xt : x = t
    · subst x
      have earlier : f (a j) < f (a (Equiv.swap j t u)) := by simpa using order
      have diff : a j ≠ y j := by rw [key]; exact B.inj.ne jt
      have mj := active h.toFixed diff
      exact (diff (h.prefixOk _ gone j mj earlier).symm).elim
    · simpa [Equiv.swap_apply_def,xj,xt] using old
        (by simpa [Equiv.swap_apply_def,xj,xt] using order)

private theorem newSpare (h : Family a U p f y) (key : y j = p) :
    Family (update a j p) (U.erase j) (a j) f y := by
  refine ⟨⟨h.inj,?_⟩,?_,?_⟩
  · intro x no
    by_cases xj : x = j
    · simp [xj,key]
    rw [update_of_ne xj]
    exact h.lock x (fun mem => no (Finset.mem_erase.mpr ⟨xj,mem⟩))
  · intro x
    rcases h.alphabet x with eq|⟨u,eq⟩
    · exact Or.inr ⟨j,by simp [eq]⟩
    by_cases uj : u = j
    · exact Or.inl (by rw [← eq,uj])
    exact Or.inr ⟨u,by simp [uj,eq]⟩
  · intro u gone x mx lt
    have uj : u ≠ j := by rintro rfl; exact gone u (by simp [key])
    obtain ⟨xj,mem⟩ := Finset.mem_erase.mp mx
    rw [update_of_ne uj] at gone
    rw [update_of_ne uj,update_of_ne xj] at lt
    rw [update_of_ne xj]
    exact h.prefixOk u gone x mem lt

private theorem newBase (B : Base a U p f) (j : Fin k) :
    Base (update a j p) (U.erase j) (a j) f :=
  ⟨(replaced B.inj B.fresh j).1,(replaced B.inj B.fresh j).2,B.order⟩

private theorem swapped (B : Base a U p f) (j t : Fin k) :
    Base (a ∘ Equiv.swap j t) (U.erase j) p f :=
  ⟨B.inj.comp (Equiv.swap j t).injective,fun _ => B.fresh _,B.order⟩

private theorem pinAt (pin : r.slot = some j) (hit : Serves y r) : y j = r.page := by
  obtain ⟨x,loc,key⟩ := hit
  have : x = j := by simpa [pin,eq_comm] using loc
  exact this ▸ key

private theorem permMove (inj : Injective a) (h : Perm a U y)
    (miss : ¬Serves a r) (hit : Serves y r) :
    ∃ w, Move (.perm a U inj) r w := by
  obtain ⟨j,loc,key⟩ := hit
  obtain ⟨t,val⟩ := h.2 j
  have eq := val.trans key
  have pin : r.slot = some j := loc.resolve_left (fun g => miss ⟨t,Or.inl g,eq⟩)
  have diff : a j ≠ y j := fun e => miss ⟨j,loc,e.trans key⟩
  have jt : j ≠ t := fun e => diff ((congrArg a e).trans val)
  have mj := active h.1 diff
  have mt := partner h.1 val.symm jt
  let c := a ∘ Equiv.swap j t
  refine ⟨.perm c (U.erase j) (inj.comp (Equiv.swap j t).injective),
    ⟨j,loc,by simp [view,c,eq],Or.inr rfl⟩,?_,?_⟩
  · intro z good srv
    change Perm a U z at good
    refine ⟨fixSwap good.1 ((pinAt pin srv).trans eq.symm) mt,?_⟩
    intro x
    obtain ⟨u,ux⟩ := good.2 x
    exact ⟨Equiv.swap j t u,by simp [c,ux]⟩
  · have size := twoSlots mj mt jt
    have pay : Trial.dist a c ≤ 2 := atTwo (j := j) (t := t)
      (fun x xj xt => by simp [c,Equiv.swap_apply_def,xj,xt])
    simp only [view,budget,Finset.card_erase_of_mem mj]
    omega

private theorem startMove (B : Base a U p f) (h : Family a U p f y)
    (miss : ¬Serves a r) (hit : Serves y r) :
    ∃ w, Move (.start a U p f B) r w := by
  obtain ⟨j,loc,key⟩ := hit
  have diff : a j ≠ y j := fun e => miss ⟨j,loc,e.trans key⟩
  have mj := active h.toFixed diff
  have size := Finset.card_pos.mpr ⟨j,mj⟩
  rcases loc with gen|pin
  · have rp : r.page = p := by
      rcases h.alphabet j with e|⟨t,e⟩
      · exact key.symm.trans e
      · exact (miss ⟨t,Or.inl gen,e.trans key⟩).elim
    obtain ⟨i,first⟩ := minSlot B ⟨j,mj⟩
    by_cases big : 2 ≤ U.card
    · refine ⟨.test a U p f i B first big,⟨i,Or.inl gen,by simp [view,rp],Or.inl rfl⟩,?_,?_⟩
      · rintro z good ⟨x,_,eq⟩
        exact ⟨good,firstFixed B first good ⟨x,eq.trans rp⟩⟩
      · simp only [budget,view,single (B.fresh i)]
        omega
    refine ⟨.tail (update a i p) ∅ (by simp),⟨i,Or.inl gen,by simp [view,rp],Or.inr (lastErase (U := U) first.1 (by omega))⟩,?_,?_⟩
    · rintro z good ⟨x,_,eq⟩
      change Family a U p f z at good
      have mx := active good.toFixed (j := x) (by rw [eq,rp]; exact B.fresh x)
      have xi := Finset.card_le_one.mp (by omega : U.card ≤ 1) x mx i first.1
      subst x
      refine ⟨good.inj,?_⟩
      intro t _
      by_cases ti : t = i
      · simp [ti,eq,rp]
      rw [update_of_ne ti]
      exact good.lock _ (fun mt => ti (Finset.card_le_one.mp (by omega : U.card ≤ 1) t mt i first.1))
    · simp only [budget,view,single (B.fresh i),Finset.card_empty]
      omega
  · rcases h.alphabet j with spare|⟨t,val⟩
    · have eq := key.symm.trans spare
      refine ⟨.start _ _ _ _ (newBase B j),⟨j,Or.inr pin,by simp [view,eq],Or.inr rfl⟩,
        fun _ good srv => newSpare good ((pinAt pin srv).trans eq),?_⟩
      simp only [view,budget,single (B.fresh j),Finset.card_erase_of_mem mj]
      omega
    · have jt : j ≠ t := fun e => diff ((congrArg a e).trans val)
      have mt := partner h.toFixed val.symm jt
      have eq := val.trans key
      refine ⟨.start _ _ _ _ (swapped B j t),⟨j,Or.inr pin,by simp [view,eq],Or.inr rfl⟩,
        fun _ good srv => swapFamily B good ((pinAt pin srv).trans eq.symm) jt mt,?_⟩
      have big := twoSlots mj mt jt
      have pay : Trial.dist a (a ∘ Equiv.swap j t) ≤ 2 := atTwo (j := j) (t := t)
        (fun x xj xt => by simp [Equiv.swap_apply_def,xj,xt])
      simp only [view,budget,Finset.card_erase_of_mem mj]
      omega

private theorem finish (U : Finset (Fin k)) (small : U.card ≤ 1) (h : Fixed a U y)
    (miss : ¬ Serves a r) (hit : Serves y r) :
    ∃ w, Move (.tail a U small) r w := by
  obtain ⟨j,loc,key⟩ := hit
  have mj := active h (j := j) (fun e => miss ⟨j,loc,e.trans key⟩)
  refine ⟨.tail (update a j r.page) ∅ (by simp),⟨j,loc,by simp [view],Or.inr (lastErase mj small)⟩,?_,?_⟩
  · intro z good srv
    change Fixed a U z at good
    obtain ⟨x,whereAt,val⟩ := srv
    have mx := active good (j := x) (fun e => miss ⟨x,whereAt,e.trans val⟩)
    have xj := Finset.card_le_one.mp small x mx j mj
    subst x
    refine ⟨good.inj,?_⟩
    intro t _
    by_cases tj : t = j
    · simp [tj,val]
    rw [update_of_ne tj]
    exact good.lock _ (fun mt => tj (Finset.card_le_one.mp small t mt j mj))
  · have pos := Finset.card_pos.mpr ⟨j,mj⟩
    have diff : a j ≠ r.page := fun e => miss ⟨j,loc,e⟩
    simp only [view,budget,single diff,Finset.card_empty]; omega

private theorem afterRestore (B : Base a U p f) (first : First a U f i)
    (big : 2 ≤ U.card) (loc : r.slot = none ∨ r.slot = some i)
    (eq : r.page = a i) :
    ∃ w, Move (.test a U p f i B first big) r w := by
  have B' : Base a (U.erase i) p f := ⟨B.inj,B.fresh,B.order⟩
  refine ⟨.start _ _ _ _ B',⟨i,loc,eq.symm,Or.inr rfl⟩,?_,?_⟩
  · rintro z ⟨good,keep⟩ ⟨x,_,val⟩
    have zi := keep ⟨x,val.trans eq⟩
    refine ⟨⟨good.inj,?_⟩,good.alphabet,?_⟩
    · intro t outside
      by_cases ti : t = i
      · rwa [ti]
      exact good.lock t (fun m => outside (Finset.mem_erase.mpr ⟨ti,m⟩))
    · exact fun t gone j mj => good.prefixOk _ gone _ (Finset.mem_erase.mp mj).2
  · simp only [view,budget,Finset.card_erase_of_mem first.1]
    rw [reverseDist,single (B.fresh i)]
    omega

private theorem testSpare (B : Base a U p f) (first : First a U f i)
    (big : 2 ≤ U.card) (pin : r.slot = some j) (eq : r.page = p)
    (mj : j ∈ U) (ji : j ≠ i) :
    ∃ w, Move (.test a U p f i B first big) r w := by
  by_cases small : U.card ≤ 2
  · let c := update (update a i p) j p
    have tiny : (U.erase j).card ≤ 1 := by rw [Finset.card_erase_of_mem mj]; omega
    refine ⟨.tail c (U.erase j) tiny,⟨j,Or.inr pin,by simp [view,c,eq],Or.inr rfl⟩,?_,?_⟩
    · rintro z ⟨good,_⟩ srv
      refine ⟨good.inj,?_⟩
      intro t out
      by_cases tj : t = j
      · simp [c,tj,← eq,pinAt pin srv]
      have no : t ∉ U := fun m => out (Finset.mem_erase.mpr ⟨tj,m⟩)
      have ti : t ≠ i := fun e => no (e.symm ▸ first.1)
      simpa [c,tj,ti] using good.lock _ no
    · have diff : update a i p j ≠ p := by simpa [ji] using B.fresh j
      simp only [budget,view,c,single diff]
      omega
  have count : 2 ≤ (U.erase j).card := by rw [Finset.card_erase_of_mem mj]; omega
  have order : First (update a j p) (U.erase j) f i := by
    refine ⟨Finset.mem_erase.mpr ⟨ji.symm,first.1⟩,?_⟩
    intro x mx xi
    obtain ⟨xj,m⟩ := Finset.mem_erase.mp mx
    simpa [ji.symm,xj] using first.2 x m xi
  refine ⟨.test _ _ _ _ _ (newBase B j) order count,
    ⟨j,Or.inr pin,by simp [view,ji,eq],Or.inr rfl⟩,?_,?_⟩
  · rintro z ⟨good,keep⟩ srv
    exact ⟨newSpare good ((pinAt pin srv).trans eq),by simpa [Keeps,ji.symm] using keep⟩
  · have pay : Trial.dist (update a i p) (update (update a j p) i (a j)) ≤ 2 :=
      atTwo (j := i) (t := j) (fun x xi xj => by simp [xi,xj])
    simp only [view,budget,Finset.card_erase_of_mem mj]
    omega

private theorem testOld (B : Base a U p f) (first : First a U f i)
    (big : 2 ≤ U.card) (pin : r.slot = some j) (eq : a t = r.page)
    (mj : j ∈ U) (mt : t ∈ U) (jt : j ≠ t) (ti : t ≠ i) :
    ∃ w, Move (.test a U p f i B first big) r w := by
  by_cases ji : j = i
  · subst j
    let c := update a i p
    have inj := (replaced B.inj B.fresh i).1
    have val : c t = r.page := by simp [c,ti,eq]
    refine ⟨.perm (c ∘ Equiv.swap i t) (U.erase i) (inj.comp (Equiv.swap i t).injective),
      ⟨i,Or.inr pin,by simp [view,val],Or.inr rfl⟩,?_,?_⟩
    · rintro z ⟨good,keep⟩ srv
      have zi := pinAt pin srv
      have gone (x) : z x ≠ a i := fun e =>
        jt (B.inj ((keep ⟨x,e⟩).symm.trans (zi.trans eq.symm)))
      have fixed : Fixed c U z := by
        refine ⟨good.inj,?_⟩
        intro x out
        have xi : x ≠ i := by rintro rfl; contradiction
        simpa [c,xi] using good.lock x out
      refine ⟨fixSwap fixed (zi.trans val.symm) mt,?_⟩
      intro x
      have pre : ∃ u, c u = z x := by
        rcases good.alphabet x with e|⟨u,e⟩
        · exact ⟨i,by simp [c,e]⟩
        have ui : u ≠ i := fun ne => gone x (e.symm.trans (congrArg a ne))
        exact ⟨u,by simp [c,ui,e]⟩
      obtain ⟨u,ux⟩ := pre
      exact ⟨Equiv.swap i t u,by simp [ux]⟩
    · have pay : Trial.dist c (c ∘ Equiv.swap i t) ≤ 2 :=
        atTwo (j := i) (t := t) (fun x xi xt => by simp [Equiv.swap_apply_def,xi,xt])
      simp only [view,budget,Finset.card_erase_of_mem mj]
      change Trial.dist c _ + _ ≤ _
      omega
  have large : 2 ≤ (U.erase j).card := twoSlots
    (Finset.mem_erase.mpr ⟨Ne.symm ji,first.1⟩) (Finset.mem_erase.mpr ⟨jt.symm,mt⟩) ti.symm
  let c := a ∘ Equiv.swap j t
  have same : c i = a i := by simp [c,Equiv.swap_apply_def,Ne.symm ji,ti.symm]
  have order : First c (U.erase j) f i := by
    refine ⟨Finset.mem_erase.mpr ⟨Ne.symm ji,first.1⟩,?_⟩
    intro x mx xi
    rw [same]
    obtain ⟨xj,m⟩ := Finset.mem_erase.mp mx
    by_cases xt : x = t
    · subst x; simpa [c] using first.2 j mj ji
    simpa [c,Equiv.swap_apply_def,xt,xj] using first.2 x m xi
  refine ⟨.test c _ _ _ (i) (swapped B j t) order large,
    ⟨j,Or.inr pin,by simp [view,ji,c,eq],Or.inr rfl⟩,?_,?_⟩
  · rintro z ⟨good,keep⟩ srv
    refine ⟨swapFamily B good ((pinAt pin srv).trans eq.symm) jt mt,?_⟩
    simpa only [Keeps,same] using keep
  · have pay : Trial.dist a c ≤ 2 :=
      atTwo (j := j) (t := t) (fun x xj xt => by simp [c,Equiv.swap_apply_def,xj,xt])
    have cap := (lockstep a c i p).trans pay
    simp only [view,budget,Finset.card_erase_of_mem mj]
    omega

private theorem testMove (B : Base a U p f) (first : First a U f i)
    (big : 2 ≤ U.card) (h : Family a U p f y) (keep : Keeps a i y)
    (miss : ¬ Serves (update a i p) r) (hit : Serves y r) :
    ∃ w, Move (.test a U p f i B first big) r w := by
  obtain ⟨j,loc,key⟩ := hit
  by_cases same : r.page = a i
  · have ji := h.inj (key.trans (same.trans (keep ⟨j,key.trans same⟩).symm))
    subst j
    exact afterRestore B first big loc same
  rcases h.alphabet j with spare|⟨t,val⟩
  · have eq := key.symm.trans spare
    have pin := loc.resolve_left (fun gen => miss ⟨i,Or.inl gen,by simp [eq]⟩)
    have ji : j ≠ i := by rintro rfl; exact miss ⟨j,loc,by simp [eq]⟩
    have mj := active h.toFixed (j := j) (by rw [spare]; exact B.fresh j)
    exact testSpare B first big pin eq mj ji
  have eq := val.trans key
  have ti : t ≠ i := by rintro rfl; exact same eq.symm
  have pin := loc.resolve_left (fun gen => miss ⟨t,Or.inl gen,by simp [ti,eq]⟩)
  have jt : j ≠ t := by rintro rfl; exact miss ⟨j,loc,by simp [ti,eq]⟩
  have mt := partner h.toFixed val.symm jt
  have mj := active h.toFixed (j := j) (by rw [← val]; exact B.inj.ne jt)
  exact testOld B first big pin eq mj mt jt ti

theorem next {s : Room k} (miss : ¬ Serves (view s) r) (ok : accepts s y)
    (hit : Serves y r) : ∃ w, Move s r w := by
  cases s with
  | start _ _ _ _ B => exact startMove B ok miss hit
  | test _ _ _ _ _ B first big => exact testMove B first big ok.1 ok.2 miss hit
  | perm _ _ inj => exact permMove inj ok miss hit
  | tail _ U small => exact finish U small ok miss hit

#print axioms next

end AllOrOne.Ordered

namespace AllOrOne.Loose
open Function Trial Ordered Lookahead Provenance Mirror
variable {k b : ℕ} {v y : Cache k} {Y : Cache k → Prop} {r : Request k}
  {U G : Finset (Fin k)} {f : ℕ → ℕ} {i j : Fin k}

def keep (Y : Cache k → Prop) (r : Request k) (y : Cache k) := Y y ∧ Serves y r

/-- Marked pages are required on active slots with at most one omission.
An omission forces all earlier marks to be in their original positions. -/
structure Fits (v : Cache k) (U G : Finset (Fin k)) (f : ℕ → ℕ)
    (y : Cache k) : Prop where
  lock : ∀ j, j ∉ U → y j = v j
  rest : ∀ i ∈ G, (∀ j ∈ U, y j ≠ v i) → ∀ l ∈ G, l ≠ i →
    (∃ t ∈ U, y t = v l) ∧ (f (v l) < f (v i) → y l = v l)

structure Regular (v : Cache k) (Y : Cache k → Prop) (b : ℕ)
    (U G : Finset (Fin k)) (f : ℕ → ℕ) : Prop where
  inj : Set.InjOn v G
  order : Injective f
  sub : G ⊆ U
  cost : 3*U.card - (G.card+1) ≤ b
  targets : ∀ y, Y y → Fits v U G f y


/-- On a full set of marks a fresh general miss reveals the missing page
up to the ordered family. Relabel only the active slots. -/
theorem family (h : Regular v Y b U U f) (miss : ∀ i, v i ≠ r.page)
    (_live : ∃ y, keep Y r y) :
    ∃ e : Fin U.card → Fin k, Injective e ∧ (∀ j, e j ∈ U) ∧
      (∀ l ∈ U, ∃ j, e j = l) ∧ Base (v ∘ e) Finset.univ r.page f ∧
      ∀ z, keep Y r z → Family (v ∘ e) Finset.univ r.page f (z ∘ e) := by
  let e : Fin U.card → Fin k := fun i => U.equivFin.symm i
  have member (i) : e i ∈ U := (U.equivFin.symm i).property
  have onto (l) (m : l ∈ U) : ∃ x, e x = l :=
    ⟨U.equivFin ⟨l,m⟩,by simp [e]⟩
  have inj : Injective e := fun _ _ eq => U.equivFin.symm.injective (Subtype.ext eq)
  have fresh (z) (hz : keep Y r z) : ∃ j, (z ∘ e) j = r.page := by
    obtain ⟨l,_,val⟩ := hz.2
    have m : l ∈ U := by
      by_contra out
      exact miss l (((h.targets z hz.1).lock l out).symm.trans val)
    obtain ⟨j,rfl⟩ := onto l m
    exact ⟨j,val⟩
  have B : Base (v ∘ e) Finset.univ r.page f :=
    ⟨fun i l eq => inj (h.inj (member i) (member l) eq),fun i => miss _,h.order⟩
  refine ⟨e,inj,member,onto,B,?_⟩
  intro z hz
  have fit := h.targets z hz.1
  obtain ⟨l,new⟩ := fresh z hz
  have gone : ∃ i, ∀ t, (z ∘ e) t ≠ (v ∘ e) i := by
    by_contra! seen
    choose g good using seen
    have gi : Injective g := by
      intro x u eq
      apply B.inj
      rw [← good,← good u,eq]
    obtain ⟨i,eq⟩ := Finite.surjective_of_injective gi l
    exact B.fresh i ((good i).symm.trans (by rw [eq,new]))
  obtain ⟨i,lost⟩ := gone
  have absent (t) (mt : t ∈ U) : z t ≠ v (e i) := by
    obtain ⟨x,rfl⟩ := onto t mt
    exact lost x
  have covers (x) : ∃ t, (z ∘ e) t = update (v ∘ e) i r.page x := by
    by_cases xi : x = i
    · exact ⟨l,by simpa [xi] using new⟩
    obtain ⟨t,mt,val⟩ := (fit.rest _ (member i) absent _ (member x) (inj.ne xi)).1
    obtain ⟨u,rfl⟩ := onto t mt
    exact ⟨u,by rw [update_of_ne xi]; exact val⟩
  choose g good using covers
  have gi : Injective g := by
    intro x u eq
    apply (replaced B.inj B.fresh i).1
    rw [← good,← good u,eq]
  have surj := Finite.surjective_of_injective gi
  constructor
  · constructor
    · intro x t
      obtain ⟨u,rfl⟩ := surj x
      obtain ⟨d,rfl⟩ := surj t
      rw [good,good]
      exact fun eq => congrArg g ((replaced B.inj B.fresh i).1 eq)
    · simp
  · intro x
    obtain ⟨u,rfl⟩ := surj x
    rw [good]
    by_cases ui : u = i
    · simp [ui]
    exact Or.inr ⟨u,(update_of_ne ui _ _).symm⟩
  · intro x gone' u _ before
    have xi : x = i := by
      by_contra ne
      exact gone' (g x) ((good x).trans (update_of_ne ne _ _))
    subst x
    exact (fit.rest _ (member i) absent _ (member u)
      (fun eq => by simp [eq] at before)).2 before

theorem pinned (h : Regular v Y b U G f) (slot : r.slot = some i)
    (mi : i ∈ U) (only : ∀ t ∈ G, v t = r.page → t = j) :
    Regular (update v i r.page) (keep Y r) (b-1) (U.erase i) ((G.erase i).erase j) f := by
  have c := h.cost
  have size := Finset.card_le_card h.sub
  have pos := Finset.card_pos.mpr ⟨_,mi⟩
  let D := (G.erase i).erase j
  have mem (t) (mt : t ∈ D) : t ≠ j ∧ t ≠ i ∧ t ∈ G := by
    simpa [D] using mt
  change Regular _ _ _ _ D _
  constructor
  · intro t mt l ml eq
    obtain ⟨_,ti,tu⟩ := mem t mt
    obtain ⟨_,li,lu⟩ := mem l ml
    rw [update_of_ne ti,update_of_ne li] at eq
    exact h.inj tu lu eq
  · exact h.order
  · intro t mt
    exact Finset.mem_erase.mpr ⟨(mem t mt).2.1,h.sub (mem t mt).2.2⟩
  · have loss (s : Finset (Fin k)) (t : Fin k) : s.card ≤ (s.erase t).card + 1 := by
      by_cases m : t ∈ s
      · rw [Finset.card_erase_of_mem m]; omega
      simp [Finset.erase_eq_of_notMem m]
    have := loss G i
    have := loss (G.erase i) j
    unfold D
    rw [Finset.card_erase_of_mem mi]
    omega
  · intro z hz
    have fit := h.targets z hz.1
    obtain ⟨t,loc,key⟩ := hz.2
    have ti : t = i := by simpa [slot,eq_comm] using loc
    subst t
    constructor
    · intro l no
      by_cases li : l = i
      · simp [li,key]
      rw [update_of_ne li]
      exact fit.lock l (fun m => no (Finset.mem_erase.mpr ⟨li,m⟩))
    · intro x mx gone l ml ne
      obtain ⟨xj,xi,xg⟩ := mem x mx
      obtain ⟨lj,li,lg⟩ := mem l ml
      simp only [update_of_ne xi,update_of_ne li] at gone ⊢
      have absent (u) (mu : u ∈ U) : z u ≠ v x := by
        by_cases ui : u = i
        · subst u; exact fun eq => xj (only x xg (eq.symm.trans key))
        exact gone u (Finset.mem_erase.mpr ⟨ui,mu⟩)
      obtain ⟨⟨u,mu,val⟩,fixed⟩ := fit.rest _ xg absent _ lg ne
      have ui : u ≠ i := by
        rintro rfl
        exact lj (only l lg (val.symm.trans key))
      exact ⟨⟨u,Finset.mem_erase.mpr ⟨ui,mu⟩,val⟩,fixed⟩

theorem added (h : Regular v Y b U G f)
    (miss : ∀ j, v j ≠ r.page) (mi : i ∈ U) (free : i ∉ G) :
    ∃ F, Regular (update v i r.page) (keep Y r) (b-1) U (insert i G) F := by
  let n := (∑ j, f (v j)) + 1
  have big (j) : f (v j) < n := Nat.lt_succ_of_le
    (Finset.single_le_sum (f := fun t => f (v t)) (by intros; omega) (Finset.mem_univ j))
  let F := Equiv.swap (f r.page) n ∘ f
  have old (j) : F (v j) = f (v j) := by
    simp [F,Equiv.swap_apply_def,h.order.ne (miss j),(big j).ne]
  have last : F r.page = n := by simp [F]
  have c := h.cost
  have size := Finset.card_le_card h.sub
  have pos := Finset.card_pos.mpr ⟨_,mi⟩
  refine ⟨F,?_⟩
  constructor
  · intro t mt l ml eq
    by_cases ti : t = i
    · subst t
      by_cases li : l = i
      · exact li.symm
      rw [update_self,update_of_ne li] at eq
      exact (miss l eq.symm).elim
    by_cases li : l = i
    · subst l
      rw [update_of_ne ti,update_self] at eq
      exact (miss t eq).elim
    rw [update_of_ne ti,update_of_ne li] at eq
    exact h.inj ((Finset.mem_insert.mp mt).resolve_left ti)
      ((Finset.mem_insert.mp ml).resolve_left li) eq
  · exact (Equiv.swap _ _).injective.comp h.order
  · exact Finset.insert_subset mi h.sub
  · rw [Finset.card_insert_of_notMem free]; omega
  · intro z hz
    have fit := h.targets z hz.1
    obtain ⟨t,_,key⟩ := hz.2
    have tu : t ∈ U := by
      by_contra out
      exact miss t ((fit.lock t out).symm.trans key)
    constructor
    · intro l out
      rw [update_of_ne (show l ≠ i by rintro rfl; contradiction)]
      exact fit.lock l out
    · intro x mx gone l ml ne
      rcases Finset.mem_insert.mp mx with eq|xg
      · exact (gone t tu (by simp [eq,key])).elim
      have xi : x ≠ i := by rintro rfl; contradiction
      simp only [update_of_ne xi,old] at gone ⊢
      rcases Finset.mem_insert.mp ml with eq|lg
      · subst l
        rw [update_self,last]
        exact ⟨⟨t,tu,key⟩,fun bad => ((big x).asymm bad).elim⟩
      have li : l ≠ i := by rintro rfl; contradiction
      rw [update_of_ne li,old]
      exact fit.rest _ xg gone _ lg ne

end AllOrOne.Loose

namespace AllOrOne.Records
open Function Trial Mirror Provenance Ordered Lookahead Credit
variable {k b n : ℕ} {s w : Room k} {a v y : Cache k} {r : Request k}
  {G : Finset (Fin k)} {i : Fin k} {f : ℕ → ℕ} {xs : List (Request k)}

def marks (s : Room k) := (slots s)ᶜ

theorem locked (h : accepts s y) : Injective y ∧ ∀ j ∈ marks s, y j = view s j := by
  cases s with
  | start a U p f B | perm a U B | tail a U B =>
    simp only [accepts] at h
    simp only [marks,slots,Finset.mem_compl,view]
    first | exact ⟨h.inj,h.lock⟩ | exact ⟨h.1.inj,h.1.lock⟩
  | test a U p f i B first big =>
    refine ⟨h.1.inj,?_⟩
    simp only [marks,slots,Finset.mem_compl,view]
    intro j out
    rw [update_of_ne (show j ≠ i from fun eq => out (eq.symm ▸ first.1))]
    exact h.1.lock j out

structure Budget (v : Cache k) (s : Room k) (b : ℕ) : Prop where
  cap : Trial.dist v (view s) + budget s ≤ b
  left : (slots s).card ≤ b
  fixed : ∀ j ∈ marks s, v j = view s j

def Choice (v : Cache k) (s : Room k) (b : ℕ) (r : Request k) :=
  0 < b ∧ ∃ i w, (r.slot = none ∨ r.slot = some i) ∧ i ∉ marks s ∧
    (marks w = marks s ∨ marks w = insert i (marks s)) ∧
    Budget (update v i r.page) w (b-1) ∧
    ∀ z, accepts s z → Serves z r → accepts w z

theorem pick (B : Budget v s b) (miss : ¬ Serves v r) (h : accepts s y)
    (hit : Serves y r) : Choice v s b r := by
  have outside (z) (ok : accepts s z) (l) (m : l ∈ marks s) :
      z l = v l := ((locked ok).2 _ m).trans (B.fixed _ m).symm
  have free (z) (ok : accepts s z) (l) (loc : r.slot = none ∨ r.slot = some l)
      (val : z l = r.page) : l ∈ slots s := by
    by_contra no
    exact miss ⟨l,loc,(outside z ok l (Finset.mem_compl.mpr no)).symm.trans val⟩
  obtain ⟨j,loc,key⟩ := hit
  have mj := free y h j loc key
  have pos := Finset.card_pos.mpr ⟨j,mj⟩
  have left := B.left
  refine ⟨by omega,?_⟩
  by_cases last : b = 1
  · let c := update v j r.page
    let t : Room k := .tail c ∅ (by simp)
    have all : marks t = insert j (marks s) := by
      ext i
      simp only [marks,t,slots,Finset.mem_compl,Finset.notMem_empty,not_false_eq_true,
        Finset.mem_insert,true_iff]
      by_cases m : i ∈ slots s
      · exact Or.inl (Finset.card_le_one.mp (by omega : (slots s).card ≤ 1) i m j mj)
      exact Or.inr m
    refine ⟨j,t,loc,by simpa [marks] using mj,Or.inr all,?_,?_⟩
    · constructor <;> simp [t,c,slots,view,budget,Trial.dist]
    intro z ok srv
    obtain ⟨l,allow,val⟩ := srv
    have lj := Finset.card_le_one.mp (by omega : (slots s).card ≤ 1) l
      (free z ok l allow val) j mj
    subst l
    refine ⟨(locked ok).1,?_⟩
    intro i _
    by_cases ij : i = j
    · simp [c,ij,val]
    unfold c
    rw [update_of_ne ij]
    exact outside z ok i (Finset.mem_compl.mpr (fun m =>
      ij (Finset.card_le_one.mp (by omega : (slots s).card ≤ 1) i m j mj)))
  have step : ∃ w, Move s r w := by
    by_cases srv : Serves (view s) r
    · obtain ⟨i,allow,val⟩ := srv
      exact ⟨s,⟨i,allow,val,Or.inl rfl⟩,fun _ ok _ => ok,by simp [Trial.dist]⟩
    exact Ordered.next srv h ⟨j,loc,key⟩
  obtain ⟨w,⟨i,allow,val,shrink⟩,pres,pay⟩ := step
  have ok := pres y h ⟨j,loc,key⟩
  have more : marks w = marks s ∨ marks w = insert i (marks s) := by
    unfold marks
    rcases shrink with same|smaller
    · exact Or.inl (by rw [same])
    right
    rw [smaller]
    ext l
    simp [or_iff_not_imp_left]
  have old : marks s ⊆ marks w := by
    rcases more with eq|eq <;> simp [eq]
  have out : i ∉ marks s := by
    intro m
    exact miss ⟨i,allow,((outside y h i m).symm.trans ((locked ok).2 i (old m))).trans val⟩
  have paid := paidCopy (v := v) (y := view w) (i := i)
    (fun e => miss ⟨i,allow,e.trans val⟩)
  rw [val] at paid
  have := triangle v (view s) (view w)
  have := B.cap
  have cap : Trial.dist (update v i r.page) (view w) + budget w ≤ b-1 := by omega
  refine ⟨i,w,allow,out,more,⟨cap,?_,?_⟩,pres⟩
  · have : (slots w).card ≤ max 1 (budget w) := by
      cases w <;> simp only [slots,budget] <;> omega
    omega
  · intro l ml
    by_cases li : l = i
    · simp [li,val]
    have m : l ∈ marks s := by
      rcases more with eq|eq <;> simpa [eq,li] using ml
    rw [update_of_ne li,← outside y h l m]
    exact (locked ok).2 _ ml

#print axioms pick

theorem record {H : Finset (Fin k)} (ord : Injective f) (free : i ∉ G)
    (more : H = G ∨ H = insert i G) (inj : Set.InjOn (update v i r.page) H) :
    ∃ F : ℕ → ℕ, Injective F ∧ ∀ z, Loose.Fits v Finset.univ G f z → Serves z r →
      Loose.Fits (update v i r.page) Finset.univ H F z := by
  have old (j) (m : j ∈ G) : update v i r.page j = v j :=
    update_of_ne (by rintro rfl; contradiction) _ _
  rcases more with eq|eq
  · subst H
    refine ⟨f,ord,fun z fit _ => ⟨by simp,?_⟩⟩
    intro j mj gone l ml ne
    rw [old _ mj] at gone
    rw [old _ ml,old _ mj]
    exact fit.rest _ mj gone _ ml ne
  subst H
  let n := (∑ j, f (v j)) + 1
  have big (j) : f (v j) < n := Nat.lt_succ_of_le
    (Finset.single_le_sum (f := fun t => f (v t)) (by intros; omega) (Finset.mem_univ j))
  let F := Equiv.swap (f r.page) n ∘ f
  have iden (j) (m : j ∈ G) : F (v j) = f (v j) := by
    have diff : v j ≠ r.page := by
      intro same
      have ji := inj (Finset.mem_insert_of_mem m) (Finset.mem_insert_self i G)
        ((old j m).trans (same.trans (by simp)))
      subst j; contradiction
    simp [F,Equiv.swap_apply_def,ord.ne diff,(big j).ne]
  have last : F r.page = n := by simp [F]
  refine ⟨F,(Equiv.swap _ _).injective.comp ord,fun z fit hit => ⟨by simp,?_⟩⟩
  obtain ⟨t,_,val⟩ := hit
  intro j mj gone l ml ne
  rcases Finset.mem_insert.mp mj with eq|jg
  · exact (gone t (Finset.mem_univ _) (by simp [eq,val])).elim
  rw [old _ jg] at gone
  rw [old _ jg,iden _ jg]
  rcases Finset.mem_insert.mp ml with eq|lg
  · subst l
    rw [update_self,last]
    exact ⟨⟨t,Finset.mem_univ _,val⟩,fun bad => ((big j).asymm bad).elim⟩
  rw [old _ lg,iden _ lg]
  exact fit.rest _ jg gone _ lg ne

#print axioms record

end AllOrOne.Records

namespace AllOrOne.Carry
open Function Trial Mirror Provenance Ordered Records Lookahead
variable {k b d t : ℕ} {v y : Cache k} {Y : Cache k → Prop} {r : Request k}
  {U G P : Finset (Fin k)} {i j : Fin k} {f : ℕ → ℕ}
  {e : Fin d → Fin k} {s : Room d}

def Apart (v : Cache k) (U G : Finset (Fin k)) :=
  ∀ i ∈ G, ∀ j ∉ U, v i ≠ v j

structure Mark (v : Cache k) (Y : Cache k → Prop) (b : ℕ)
    (P U G : Finset (Fin k)) (f : ℕ → ℕ) : Prop where
  base : Loose.Regular v Y b U G f
  disj : ∀ i ∈ P, i ∉ U
  apart : Apart v U G
  bank : k ≤ b+P.card
  save : k+2*U.card ≤ b+P.card+G.card+1
  finalSlot : U.card = 1 → b+P.card = k →
    ∀ y, Y y → ∀ i ∈ U, ∀ j ∉ U, y i ≠ v j

structure Projected (v : Cache k) (Y : Cache k → Prop) (b : ℕ)
    (P : Finset (Fin k)) (e : Fin d → Fin k) (s : Room d) (t : ℕ) : Prop where
  inj : Injective e
  budget : Records.Budget (v ∘ e) s t
  small : t ≤ b
  save : k+t ≤ b+P.card+(slots s).card
  avoid : ∀ j ∈ slots s, e j ∉ P
  fit : ∀ y, Y y → accepts s (y ∘ e) ∧
    (∀ l, l ∉ Set.range e → y l = v l) ∧
    (∀ j l, y (e j) = y l → e j = l)

def Mode (v : Cache k) (Y : Cache k → Prop) (b : ℕ) (P : Finset (Fin k)) :=
  (∃ U G f, Mark v Y b P U G f) ∨
  ∃ (d : ℕ) (e : Fin d → Fin k) (s : Room d) (t : ℕ), Projected v Y b P e s t

def Step (v : Cache k) (Y : Cache k → Prop) (b : ℕ) (P : Finset (Fin k))
    (r : Request k) :=
  0 < b ∧ ∃ i Q, (r.slot = none ∨ r.slot = some i) ∧ i ∉ P ∧
    (Q = P ∨ (Q = insert i P ∧ ∀ l ∈ P, v l ≠ r.page)) ∧
    Mode (update v i r.page) (Loose.keep Y r) (b-1) Q

theorem bank (h : Mode v Y b P) : k ≤ b+P.card := by
  rcases h with ⟨U,G,f,h⟩|⟨_,_,_,_,h⟩
  · exact h.bank
  have := h.budget.left
  have := h.save
  omega

theorem fixed (h : Mode v Y b P) (target : Y y) (m : i ∈ P) : y i = v i := by
  rcases h with ⟨U,G,f,h⟩|⟨d,e,s,t,h⟩
  · exact (h.base.targets _ target).lock _ (h.disj _ m)
  by_cases range : i ∈ Set.range e
  · obtain ⟨j,rfl⟩ := range
    have mj : j ∈ marks s := Finset.mem_compl.mpr (fun a => h.avoid _ a m)
    exact ((locked (h.fit y target).1).2 j mj).trans (h.budget.fixed j mj).symm
  exact (h.fit y target).2.1 _ range

theorem projected (h : Projected v Y b P e s t) (miss : ¬ Serves v r)
    (live : ∃ y, Loose.keep Y r y) : Step v Y b P r := by
  have seen (z) (hz : Loose.keep Y r z) :
      ∃ j, (r.slot = none ∨ r.slot = some (e j)) ∧ z (e j) = r.page := by
    obtain ⟨l,loc,key⟩ := hz.2
    have range : l ∈ Set.range e := by
      by_contra no
      exact miss ⟨l,loc,((h.fit z hz.1).2.1 l no).symm.trans key⟩
    obtain ⟨j,rfl⟩ := range
    exact ⟨j,loc,key⟩
  obtain ⟨w,hw⟩ := live
  obtain ⟨j,loc,_⟩ := seen w hw
  let u : Request d := ⟨r.page,if r.slot = none then none else some j⟩
  have equiv (l) : (u.slot = none ∨ u.slot = some l) ↔
      (r.slot = none ∨ r.slot = some (e l)) := by
    rcases loc with gen|pin
    · simp [u,gen]
    · simp [u,pin,h.inj.eq_iff]
  have bad : ¬ Serves (v ∘ e) u := by
    rintro ⟨l,allow,key⟩
    exact miss ⟨_,(equiv l).mp allow,key⟩
  have serves (z) (hz : Loose.keep Y r z) : Serves (z ∘ e) u := by
    obtain ⟨l,allow,key⟩ := seen z hz
    exact ⟨l,(equiv l).mpr allow,key⟩
  obtain ⟨pos,i,W,allow,free,more,B,pres⟩ :=
    Records.pick h.budget bad (h.fit w hw.1).1 (serves w hw)
  have mi : i ∈ slots s := by simpa [marks] using free
  have out := h.avoid i mi
  have step : (update v (e i) r.page) ∘ e = update (v ∘ e) i u.page := by
    funext l
    by_cases li : l = i
    · simp [li,u]
    simp [update_of_ne li,update_of_ne (h.inj.ne li)]
  rw [← step] at B
  have fit (z) (hz : Loose.keep Y r z) :
      accepts W (z ∘ e) ∧
      (∀ l, l ∉ Set.range e → z l = update v (e i) r.page l) ∧
      (∀ j l, z (e j) = z l → e j = l) := by
    refine ⟨pres _ (h.fit z hz.1).1 (serves z hz),?_,(h.fit z hz.1).2.2⟩
    intro l no
    rw [update_of_ne (show l ≠ e i from fun eq => no ⟨i,eq.symm⟩)]
    exact (h.fit z hz.1).2.1 _ no
  have small := h.small
  have save := h.save
  have old : marks s ⊆ marks W := by rcases more with eq|eq <;> simp [eq]
  have avoid (l) (ml : l ∈ slots W) : e l ∉ P := by
    apply h.avoid
    by_contra no
    exact (Finset.mem_compl.mp (old (Finset.mem_compl.mpr no))) ml
  have sum (x : Room d) : (marks x).card + (slots x).card = d := by
    have := Finset.card_le_univ (slots x)
    simp only [Fintype.card_fin] at this
    simp [marks]
  have := sum s
  have := sum W
  rcases more with same|inc
  · have := congrArg Finset.card same
    exact ⟨by omega,e i,P,(equiv i).mp allow,out,Or.inl rfl,Or.inr
      ⟨d,e,W,t-1,h.inj,B,by omega,by omega,avoid,fit⟩⟩
  have now : i ∈ marks W := by simp [inc]
  have hit : w (e i) = r.page := by
    have same := ((locked (fit w hw).1).2 i now).trans (B.fixed i now).symm
    simpa using same
  have different (l) (ml : l ∈ P) : v l ≠ r.page := by
    intro eq
    have was := fixed (Or.inr ⟨d,e,s,t,h⟩ : Mode v Y b P) hw.1 ml
    have il := (fit w hw).2.2 i l (hit.trans (was.trans eq).symm)
    exact out (il.symm ▸ ml)
  have less := congrArg Finset.card inc
  rw [Finset.card_insert_of_notMem free] at less
  refine ⟨by omega,e i,insert (e i) P,(equiv i).mp allow,out,Or.inr ⟨rfl,different⟩,
    Or.inr ⟨d,e,W,t-1,h.inj,B,by omega,?_,?_,fit⟩⟩
  · rw [Finset.card_insert_of_notMem out]
    omega
  · intro l ml m
    rcases Finset.mem_insert.mp m with eq|was
    · have li := h.inj eq
      exact Finset.mem_compl.mp now (li ▸ ml)
    exact avoid l ml was

#print axioms projected

theorem saturated (h : Mark v Y b P U U f) (gen : r.slot = none)
    (miss : ¬ Serves v r) (live : ∃ y, Loose.keep Y r y) : Step v Y b P r := by
  have fresh (i) : v i ≠ r.page := fun eq => miss ⟨i,Or.inl gen,eq⟩
  obtain ⟨e,inj,mem,onto,B,fam⟩ := Loose.family h.base fresh live
  let s : Room U.card := .start _ _ _ _ B
  obtain ⟨w,hw⟩ := live
  obtain ⟨i,_,val⟩ := hw.2
  have mi : i ∈ U := by
    by_contra no
    exact fresh i (((h.base.targets w hw.1).lock i no).symm.trans val)
  have pos := Finset.card_pos.mpr ⟨_,mi⟩
  have proj : Projected v (Loose.keep Y r) b P e s (2*U.card-1) := by
    refine ⟨inj,?_,?_,?_,fun l _ m => h.disj _ m (mem l),?_⟩
    · constructor <;> simp [s,marks,slots,budget,view,Trial.dist]
      omega
    · have := h.base.cost
      omega
    · have := h.save
      simp [s,slots]; omega
    intro z hz
    have fixed (l) (out : l ∉ U) := (h.base.targets z hz.1).lock l out
    refine ⟨fam z hz,fun l no => fixed l (fun m => no (onto l m)),?_⟩
    intro j l eq
    by_cases ml : l ∈ U
    · obtain ⟨x,rfl⟩ := onto l ml
      exact congrArg e ((fam z hz).inj eq)
    have key := eq.trans (fixed l ml)
    rcases (fam z hz).alphabet j with p|⟨x,p⟩
    · exact (fresh l (key.symm.trans p)).elim
    exact (h.apart _ (mem x) l ml (p.trans key)).elim
  have next := projected proj miss ⟨w,hw,hw.2⟩
  have same : Loose.keep (Loose.keep Y r) r = Loose.keep Y r := by
    funext z; simp [Loose.keep]
  unfold Step at next ⊢
  rwa [same] at next

theorem extendMarks (h : Mark v Y b P U G f) (gen : r.slot = none)
    (miss : ¬ Serves v r) (mi : i ∈ U) (free : i ∉ G) : Step v Y b P r := by
  have fresh (j) : v j ≠ r.page := fun eq => miss ⟨j,Or.inl gen,eq⟩
  obtain ⟨F,reg⟩ := Loose.added h.base fresh mi free
  have size := Finset.card_le_card (Finset.insert_subset mi h.base.sub)
  rw [Finset.card_insert_of_notMem free] at size
  have := h.base.cost
  have := h.save
  refine ⟨by omega,i,P,Or.inl gen,fun m => h.disj _ m mi,Or.inl rfl,
    Or.inl ⟨_,_,_,reg,h.disj,?_,by omega,?_,?_⟩⟩
  · intro l ml j out
    have ji : j ≠ i := by rintro rfl; contradiction
    rw [update_of_ne ji]
    rcases Finset.mem_insert.mp ml with eq|m
    · subst l
      rw [update_self]
      exact (fresh j).symm
    rw [update_of_ne (show l ≠ i by rintro rfl; contradiction)]
    exact h.apart _ m _ out
  · rw [Finset.card_insert_of_notMem free]
    omega
  · intro one _ z hz l ml j out
    obtain ⟨x,_,key⟩ := hz.2
    have mx : x ∈ U := by
      by_contra no
      exact fresh x (((h.base.targets z hz.1).lock x no).symm.trans key)
    have lx := Finset.card_le_one.mp one.le _ ml _ mx
    have ji : j ≠ i := by rintro rfl; contradiction
    rw [lx,key,update_of_ne ji]
    exact (fresh j).symm

#print axioms saturated
#print axioms extendMarks

private theorem value (pin : r.slot = some i) (srv : Serves y r) : y i = r.page := by
  obtain ⟨l,loc,key⟩ := srv
  have li : l = i := by simpa [pin,eq_comm] using loc
  exact li ▸ key

/-- When the duplicate pin leaves just one slot and no slack,
the other slot must still hold one of the two distinct marks. -/
theorem lastDuplicate (h : Mark v Y b P U G f) (mi : i ∈ U)
    (pin : r.slot = some i) (dup : ∃ x ∈ P, v x = r.page)
    (one : (U.erase i).card = 1) (all : G = U)
    (hz : Loose.keep Y r y) (ml : j ∈ U.erase i) :
    ∀ l ∉ U.erase i, y j ≠ update v i r.page l := by
  subst G
  obtain ⟨x,mx,key⟩ := dup
  have diff (t) (mt : t ∈ U) : v t ≠ r.page := by
    rw [← key]; exact h.apart _ mt _ (h.disj _ mx)
  have seen : ∃ t ∈ U, ∃ u ∈ U, y u = v t := by
    by_cases e : ∃ u ∈ U, y u = v i
    · exact ⟨i,mi,e⟩
    push Not at e
    obtain ⟨ji,m⟩ := Finset.mem_erase.mp ml
    exact ⟨j,m,((h.base.targets y hz.1).rest i mi e j m ji).1⟩
  obtain ⟨t,mt,u,mu,eq⟩ := seen
  have ui : u ≠ i := by
    rintro rfl
    exact diff t mt (eq.symm.trans (value pin hz.2))
  have ju := Finset.card_le_one.mp one.le _ ml _ (Finset.mem_erase.mpr ⟨ui,mu⟩)
  intro l out
  rw [ju,eq]
  by_cases li : l = i
  · rw [li,update_self]; exact diff t mt
  rw [update_of_ne li]
  exact h.apart _ mt _ (fun m => out (Finset.mem_erase.mpr ⟨li,m⟩))

private theorem loss (s : Finset (Fin k)) (t : Fin k) :
    s.card ≤ (s.erase t).card + 1 := by
  by_cases m : t ∈ s
  · rw [Finset.card_erase_of_mem m]; omega
  simp [Finset.erase_eq_of_notMem m]

theorem pinned (h : Mark v Y b P U G f) (mi : i ∈ U) (pin : r.slot = some i)
    (live : ∃ y, Loose.keep Y r y) : Step v Y b P r := by
  have out : i ∉ P := fun m => h.disj _ m mi
  have size := Finset.card_le_card h.base.sub
  have pos := Finset.card_pos.mpr ⟨_,mi⟩
  have := h.base.cost
  have budget := h.save
  have bank := h.bank
  have choose : ∃ j, (∀ t ∈ G, v t = r.page → t = j) ∧
      ((∃ x ∈ P, v x = r.page) → j = i) := by
    by_cases e : ∃ t ∈ G, v t = r.page
    · obtain ⟨t,mt,val⟩ := e
      refine ⟨t,fun l ml eq => h.base.inj ml mt (eq.trans val.symm),?_⟩
      rintro ⟨x,mx,key⟩
      exact (h.apart t mt _ (h.disj x mx) (val.trans key.symm)).elim
    exact ⟨i,fun l ml eq => (e ⟨l,ml,eq⟩).elim,fun _ => rfl⟩
  obtain ⟨j,only,dupe⟩ := choose
  have reg := Loose.pinned h.base pin mi only
  have apart : Apart (update v i r.page) (U.erase i) ((G.erase i).erase j) := by
    intro x m l no
    simp only [Finset.mem_erase] at m
    rw [update_of_ne m.2.1]
    by_cases li : l = i
    · rw [li,update_self]; exact fun eq => m.1 (only _ m.2.2 eq)
    rw [update_of_ne li]
    exact h.apart _ m.2.2 _ (fun a => no (Finset.mem_erase.mpr ⟨li,a⟩))
  have disj (x) (m : x ∈ P) : x ∉ U.erase i :=
    fun a => h.disj x m (Finset.mem_erase.mp a).2
  have dec := Finset.card_erase_of_mem mi
  have := loss G i
  by_cases dup : ∃ x ∈ P, v x = r.page
  · have strict : k < b+P.card := by
      by_contra! le
      have one : U.card = 1 := by omega
      obtain ⟨x,mx,key⟩ := dup
      obtain ⟨z,hz⟩ := live
      exact h.finalSlot one (by omega) z hz.1 i mi x (h.disj x mx)
        ((value pin hz.2).trans key.symm)
    have low : G.card ≤ ((G.erase i).erase j).card + 1 := by
      rw [dupe dup,Finset.erase_idem]
      exact loss G i
    refine ⟨by omega,i,P,Or.inr pin,out,Or.inl rfl,Or.inl
      ⟨_,_,_,reg,disj,apart,by omega,by omega,?_⟩⟩
    intro one tight z hz l ml
    have all : G = U := Finset.eq_of_subset_of_card_le h.base.sub (by omega)
    exact lastDuplicate h mi pin dup one all hz ml
  push Not at dup
  have := loss (G.erase i) j
  have card := Finset.card_insert_of_notMem out
  refine ⟨by omega,i,insert i P,Or.inr pin,out,Or.inr ⟨rfl,dup⟩,
    Or.inl ⟨_,_,_,reg,?_,apart,by omega,by omega,?_⟩⟩
  · intro x m
    rcases Finset.mem_insert.mp m with eq|old
    · simp [eq]
    exact disj x old
  · intro one tight
    omega

theorem next (h : Mode v Y b P) (miss : ¬ Serves v r)
    (live : ∃ y, Loose.keep Y r y) : Step v Y b P r := by
  rcases h with ⟨U,G,f,h⟩|⟨_,_,_,_,h⟩
  · obtain ⟨z,hz⟩ := live
    obtain ⟨i,loc,val⟩ := hz.2
    have mi : i ∈ U := by
      by_contra no
      exact miss ⟨i,loc,((h.base.targets z hz.1).lock i no).symm.trans val⟩
    rcases loc with gen|pin
    · by_cases eq : G = U
      · subst G; exact saturated h gen miss ⟨z,hz⟩
      have notSub : ¬ U ⊆ G := fun sub => eq (Finset.Subset.antisymm h.base.sub sub)
      obtain ⟨j,mj,out⟩ := Finset.not_subset.mp notSub
      exact extendMarks h gen miss mj out
    exact pinned h mi pin ⟨z,hz⟩
  exact projected h miss live

#print axioms lastDuplicate
#print axioms pinned
#print axioms next

end AllOrOne.Carry

namespace AllOrOne.Rollover
open Function Trial Mirror Provenance Lookahead
variable {k b n d : ℕ} {a v y : Cache k} {r : Request k} {xs rs : List (Request k)}
  {P : Finset (Fin k)} {f : ℕ → ℕ}

structure State (a : Cache k) where
  past : List (Request k)
  v : Cache k
  n : ℕ
  b : ℕ
  P : Finset (Fin k)
  f : ℕ → ℕ
  Y : Cache k → Prop
  opt : Opt a past n
  mode : Carry.Mode v Y b P
  cover : ∀ y, Ends a past n y → Y y
  inj : Set.InjOn v P
  ord : Injective f
  extra : ∀ y, Ends a past (n+1) y → Loose.Fits v Finset.univ P f y

theorem nextLayer (u : State a) (path : Ends a (u.past++[r]) (u.n+1) y) :
    Loose.Fits u.v Finset.univ u.P u.f y := by
  obtain ⟨z,q,t,pre,rest,eq⟩ := splitPath u.past path
  have := u.opt.2 q (forget pre)
  by_cases same : t = 0
  · have yz := (still rest same).1
    subst z
    exact u.extra _ (by rwa [← show q = u.n+1 by omega])
  have close := (distLe rest).trans (by omega : t ≤ 1)
  have old {j} (m : j ∈ u.P) := Carry.fixed u.mode (u.cover z (by rwa [← show q = u.n by omega])) m
  refine ⟨by simp,?_⟩
  intro i mi gone l ml ne
  have diff : z i ≠ y i := fun e => gone i (Finset.mem_univ _) (e.symm.trans (old mi))
  have hit := (other close diff ne).symm.trans (old ml)
  exact ⟨⟨l,Finset.mem_univ _,hit⟩,fun _ => hit⟩

theorem restart (u : State a) (hk : 0 < k) :
    Carry.Mode u.v (Loose.Fits u.v Finset.univ u.P u.f) (u.b+(2*k-1)) ∅ := by
  have bal := Carry.bank u.mode
  left
  refine ⟨Finset.univ,u.P,u.f,⟨u.inj,u.ord,Finset.subset_univ _,?_,fun _ h => h⟩,
    by simp,by simp [Carry.Apart],?_,?_,by simp⟩ <;>
    simp only [Finset.card_univ,Fintype.card_fin,Finset.card_empty] <;> omega

theorem distinct {i : Fin k} {Q : Finset (Fin k)} {p : ℕ}
    (inj : Set.InjOn v P) (free : i ∉ P)
    (more : Q = P ∨ (Q = insert i P ∧ ∀ l ∈ P, v l ≠ p)) :
    Set.InjOn (update v i p) Q := by
  have sub : Q ⊆ insert i P := by rcases more with eq|⟨eq,_⟩ <;> simp [eq]
  have prior (j) (mj : j ∈ Q) (ji : j ≠ i) : j ∈ P :=
    (Finset.mem_insert.mp (sub mj)).resolve_left ji
  have avoid (mi : i ∈ Q) : ∀ l ∈ P, v l ≠ p := by
    rcases more with eq|⟨_,old⟩
    · exact (free (eq ▸ mi)).elim
    exact old
  intro j mj l ml eq
  by_cases ji : j = i
  · subst j
    by_cases li : l = i
    · exact li.symm
    rw [update_self,update_of_ne li] at eq
    exact (avoid mj l (prior _ ml li) eq.symm).elim
  by_cases li : l = i
  · subst l
    rw [update_of_ne ji,update_self] at eq
    exact (avoid ml j (prior _ mj ji) eq).elim
  rw [update_of_ne ji,update_of_ne li] at eq
  exact inj (prior _ mj ji) (prior _ ml li) eq

def Valid (u : State a) (r : Request k) (w : State a) :=
  w.past = u.past++[r] ∧
  (∃ i, (r.slot = none ∨ r.slot = some i) ∧ w.v = update u.v i r.page) ∧
  1+w.b+(2*k-1)*u.n = u.b+(2*k-1)*w.n

theorem advance (hk : 0 < k) (u : State a) (miss : ¬ Serves u.v r) :
    ∃ w, Valid u r w := by
  obtain ⟨m,opt,lo,hi⟩ := nextOpt hk u.opt r
  obtain ⟨z,path⟩ := endpoint opt.1
  rcases (show m = u.n ∨ m = u.n+1 by omega) with eq|eq
  · subst m
    have cover (y) (e : Ends a (u.past++[r]) u.n y) : Loose.keep u.Y r y := by
      refine ⟨?_,Credit.served e⟩
      obtain ⟨x,q,t,pre,rest,total⟩ := splitPath u.past e
      have := u.opt.2 q (forget pre)
      have yx := (still rest (by omega)).1
      subst x
      exact u.cover y (by rwa [← show q = u.n by omega])
    obtain ⟨pos,i,Q,loc,free,more,mode⟩ := Carry.next u.mode miss ⟨z,cover z path⟩
    have inj := distinct u.inj free more
    obtain ⟨F,ord,keep⟩ := Records.record (r := r) u.ord free (more.imp_right And.left) inj
    refine ⟨⟨_,_,_,_,_,_,_,opt,mode,cover,inj,ord,?_⟩,rfl,⟨i,loc,rfl⟩,?_⟩
    · exact fun y e => keep y (nextLayer u e) (Credit.served e)
    · change 1+(u.b-1)+(2*k-1)*u.n = u.b+(2*k-1)*u.n
      omega
  · subst m
    have cover (y) (e : Ends a (u.past++[r]) (u.n+1) y) :
        Loose.keep (Loose.Fits u.v Finset.univ u.P u.f) r y :=
      ⟨nextLayer u e,Credit.served e⟩
    obtain ⟨pos,i,Q,loc,free,more,mode⟩ := Carry.next (restart u hk) miss ⟨z,cover z path⟩
    have inj := distinct (v := u.v) (by simp [Set.InjOn]) free more
    refine ⟨⟨_,_,_,_,_,id,_,opt,mode,cover,inj,injective_id,?_⟩,rfl,⟨i,loc,rfl⟩,?_⟩
    · intro y _
      have size : Q.card ≤ 1 := by rcases more with eq|⟨eq,_⟩ <;> simp [eq]
      refine ⟨by simp,?_⟩
      intro j mj _ l ml ne
      exact (ne (Finset.card_le_one.mp size _ ml _ mj)).elim
    · change 1+(u.b+(2*k-1)-1)+(2*k-1)*u.n = u.b+(2*k-1)*(u.n+1)
      rw [Nat.mul_succ]
      omega

#print axioms restart
#print axioms advance

open Classical in
noncomputable def strategy (hk : 0 < k) (a : Cache k) : Policy k (State a) where
  view := State.v
  step u r := if miss : ¬ Serves u.v r then (advance hk u miss).choose else u
  lazyMiss u r miss := by
    simp only [dif_pos miss]
    exact (advance hk u miss).choose_spec.2.1

theorem bound (hk : 0 < k) (u : State a) (path : Run a (u.past++rs) d) :
    cost (strategy hk a) u rs + (2*k-1)*u.n ≤ (2*k-1)*d + u.b := by
  induction rs generalizing u d with
  | nil =>
    rw [List.append_nil] at path
    have := Nat.mul_le_mul_left (2*k-1) (u.opt.2 d path)
    rw [cost]
    omega
  | cons r rs ih =>
    rw [cost]
    by_cases miss : ¬ Serves u.v r
    · let w := (strategy hk a).step u r
      have valid : Valid u r w := by
        simp only [w,strategy,dif_pos miss]
        exact (advance hk u miss).choose_spec
      obtain ⟨past,⟨i,loc,eq⟩,paid⟩ := valid
      have future := ih w (d := d) (by rw [past]; simpa using path)
      change Trial.dist u.v w.v + cost _ w rs + _ ≤ _
      rw [eq,single (fun same => miss ⟨_,loc,same⟩)]
      omega
    · obtain ⟨q,short,le⟩ := Rise.skip path
      have := ih u short
      have := Nat.mul_le_mul_left (2*k-1) le
      have stay : (strategy hk a).step u r = u := by simp only [strategy,dif_neg miss]
      rw [stay,show Trial.dist ((strategy hk a).view u) ((strategy hk a).view u) = 0
        by simp [Trial.dist]]
      omega

def initial (a : Cache k) (inj : Injective a) : State a where
  past := []
  v := a
  n := 0
  b := 0
  P := Finset.univ
  f := id
  Y := fun y => y = a
  opt := ⟨.nil _,fun _ _ => Nat.zero_le _⟩
  mode := by
    refine Or.inl ⟨∅,∅,id,⟨by simp [Set.InjOn],injective_id,by simp,by simp,?_⟩,
      by simp,by simp [Carry.Apart],by simp,by simp,by simp⟩
    intro y eq
    subst y
    constructor <;> simp
  cover := by intro y path; cases path; rfl
  inj := inj.injOn
  ord := injective_id
  extra := by intro y path; cases path

/-- One deterministic policy for every finite request stream, with no
additive allowance. The competing run can make arbitrary simultaneous
changes, including speculative changes and duplicate pages. -/
theorem competitive (hk : 0 < k) (inj : Injective a) (path : Run a rs d) :
    cost (strategy hk a) (initial a inj) rs ≤ (2*k-1)*d := by
  have cap := bound hk (initial a inj) (rs := rs) (d := d) (by exact path)
  simpa [initial] using cap

#print axioms competitive

end AllOrOne.Rollover

/- The deterministic All-or-One model of Chrobak et al. §2.
There are no free initial pages. Removing a page is free. Writing a
nonempty page different from the previous content costs one per slot. -/
namespace AllOrOne.Paging
open Function Trial
variable {k : ℕ} {M : Type} {rs : List (Request k)} {d : ℕ} {r : Request k}

abbrev Config (k : ℕ) := Fin k → Option ℕ
def empty (k : ℕ) : Config k := fun _ => none

def serves (v : Config k) (r : Request k) :=
  ∃ i, (r.slot = none ∨ r.slot = some i) ∧ v i = some r.page

def charge (a b : Option ℕ) : ℕ :=
  if b = none ∨ a = b then 0 else 1

def loads (a b : Config k) := ∑ i, charge (a i) (b i)

inductive Schedule : Config k → List (Request k) → ℕ → Prop
  | nil (a) : Schedule a [] 0
  | step {a b r rs n} : serves b r → Schedule b rs n →
      Schedule a (r::rs) (loads a b+n)

structure Algorithm (k : ℕ) (M : Type) where
  cache : M → Config k
  start : M
  init : cache start = empty k
  step : M → Request k → M
  valid : ∀ s r, serves (cache (step s r)) r

def paid (g : Algorithm k M) (s : M) : List (Request k) → ℕ
  | [] => 0
  | r::xs => loads (g.cache s) (g.cache (g.step s r)) + paid g (g.step s r) xs

/-- Empty slots start with distinct dummy names below k. Real pages have
labels k+p. A free eviction can be delayed to the next retrieval. -/
def encode (r : Request k) : Request k := ⟨k+r.page,r.slot⟩
def dummy (k : ℕ) : Cache k := Fin.val

def extendsCache (a : Config k) (v : Cache k) :=
  ∀ i p, a i = some p → v i = k+p

def fill (v : Cache k) (a : Config k) : Cache k :=
  fun i => match a i with
    | none => v i
    | some p => k+p

theorem translated {a : Config k} {v : Cache k} (matchesOld : extendsCache a v)
    (path : Schedule a rs d) : ∃ c, Run v (rs.map encode) c ∧ c ≤ d := by
  induction path generalizing v with
  | nil => exact ⟨0,.nil _,le_rfl⟩
  | @step a b r rs n srv _ ih =>
    have extendsNew : extendsCache b (fill v b) := by
      intro i p val
      simp [fill,val]
    obtain ⟨c,ok,le⟩ := ih extendsNew
    obtain ⟨j,loc,key⟩ := srv
    have hit : Serves (fill v b) (encode r) := ⟨j,loc,extendsNew j _ key⟩
    refine ⟨_,.step hit ok,Nat.add_le_add ?_ le⟩
    apply Finset.sum_le_sum
    intro i _
    cases val : b i with
    | none => simp [fill,val,charge]
    | some p =>
      by_cases same : a i = some p
      · have e := matchesOld i p same
        simp [fill,val,charge,same,e]
      · simp [fill,val,charge,same]
        split <;> omega

def readPage (k x : ℕ) := if k ≤ x then some (x-k) else none
def decode (v : Cache k) : Config k := fun i => readPage k (v i)

theorem decodeHit {v : Cache k} (hit : Serves v (encode r)) : serves (decode v) r := by
  obtain ⟨i,loc,key⟩ := hit
  exact ⟨i,loc,by simp [decode,key,encode,readPage]⟩

theorem decodeCost (v w : Cache k) : loads (decode v) (decode w) ≤ Trial.dist v w := by
  apply Finset.sum_le_sum
  intro i _
  by_cases eq : v i = w i
  · simp [charge,decode,eq]
  simp only [charge,if_neg eq]
  split <;> omega

noncomputable def online (k : ℕ) (hk : 0 < k) :
    Algorithm k (Rollover.State (dummy k)) where
  cache s := decode s.v
  start := Rollover.initial (dummy k) Fin.val_injective
  init := by
    funext i
    simp [decode,empty,Rollover.initial,dummy,readPage,i.isLt]
  step s r := (Rollover.strategy hk (dummy k)).step s (encode r)
  valid s r := by
    apply decodeHit
    by_cases hit : Serves s.v (encode r)
    · simp [Rollover.strategy,hit]
    obtain ⟨i,loc,eq⟩ := (Rollover.strategy hk (dummy k)).lazyMiss s (encode r) hit
    change Serves ((Rollover.strategy hk (dummy k)).view _) _
    rw [eq]
    exact ⟨i,loc,by simp⟩

theorem simulate (hk : 0 < k) (s : Rollover.State (dummy k)) (xs : List (Request k)) :
    paid (online k hk) s xs ≤ cost (Rollover.strategy hk (dummy k)) s (xs.map encode) := by
  induction xs generalizing s with
  | nil => simp [paid,cost]
  | cons r rs ih =>
    rw [paid,List.map_cons,cost]
    exact Nat.add_le_add (decodeCost s.v ((online k hk).step s r).v)
      (ih ((online k hk).step s r))

/-- The online algorithm starts empty, uses only the current request,
and pays at most 2k−1 times every offline schedule on the same input. -/
theorem upper (hk : 0 < k) (path : Schedule (empty k) rs d) :
    paid (online k hk) (online k hk).start rs ≤ (2*k-1)*d := by
  obtain ⟨c,run,le⟩ := translated (v := dummy k) (by simp [extendsCache,empty]) path
  exact (simulate hk _ rs).trans
    ((Rollover.competitive hk (a := dummy k) Fin.val_injective run).trans
      (Nat.mul_le_mul_left _ le))

#print axioms upper

end AllOrOne.Paging

/- Matching lower bound. The hidden destination attack is prior work,
see Castenow et al. This file covers nonlazy deterministic algorithms,
an empty start, free eviction and an arbitrary additive allowance. -/
namespace AllOrOne.Optimal
open Function Trial Paging
variable {k : ℕ} {M : Type} {xs : List (Request k)} {d : ℕ} {y v : Cache k}

def filled (v : Cache k) : Config k := fun i => some (v i)

theorem complete (path : Run v xs d) : Schedule (filled v) xs d := by
  induction path with
  | nil => exact .nil _
  | @step a b r rs n hit _ ih =>
    have eq : Trial.dist a b = loads (filled a) (filled b) := by
      simp [Trial.dist,loads,filled,charge]
    obtain ⟨j,loc,key⟩ := hit
    rw [eq]
    exact .step ⟨j,loc,by simp [filled,key]⟩ ih

theorem startEmpty (path : Run v xs d) :
    ∃ c, Schedule (empty k) xs c ∧ c ≤ k+d := by
  cases path with
  | nil => exact ⟨0,.nil _,by omega⟩
  | @step _ b r rs n hit rest =>
    obtain ⟨j,loc,key⟩ := hit
    have pay : loads (empty k) (filled b) = k := by simp [loads,filled,empty,charge]
    exact ⟨_,.step ⟨j,loc,by simp [filled,key]⟩ (complete rest),by rw [pay]; omega⟩

def debt (v : Cache k) (x : Config k) := loads (filled v) x

theorem triangle (v : Cache k) (x y : Config k) :
    debt v y ≤ debt v x + loads x y := by
  unfold debt loads
  rw [← Finset.sum_add_distrib]
  apply Finset.sum_le_sum
  intro i _
  unfold charge
  split_ifs <;> first | omega | grind

theorem copy {x : Config k} {i : Fin k} {p : ℕ} (key : x i = some p) (bad : v i ≠ p) :
    1 + debt (update v i p) x = debt v x := by
  rw [← single bad]
  unfold debt loads Trial.dist
  rw [← Finset.sum_add_distrib]
  apply Finset.sum_congr rfl
  intro j _
  by_cases eq : j = i
  · subst j; simp [filled,key,charge,bad]
  simp [filled,update_of_ne eq]

open Classical in
noncomputable def follow (A : Algorithm k M) : Policy k (Cache k × M) where
  view := Prod.fst
  step u r := (if Serves u.1 r then u.1 else update u.1 (A.valid u.2 r).choose r.page,
    A.step u.2 r)
  lazyMiss u r miss := ⟨_,(A.valid u.2 r).choose_spec.1,by simp [miss]⟩

theorem lazyCost (A : Algorithm k M) (v : Cache k) (s : M) (rs : List (Request k)) :
    cost (follow A) (v,s) rs ≤ paid A s rs + debt v (A.cache s) := by
  induction rs generalizing s v with
  | nil => simp [cost]
  | cons r rs ih =>
    have tri := triangle v (A.cache s) (A.cache (A.step s r))
    rw [cost,paid]
    by_cases hit : Serves v r
    · have move : (follow A).step (v,s) r = (v,A.step s r) := by simp [follow,hit]
      rw [move]
      change Trial.dist v v + _ ≤ _
      rw [show Trial.dist v v = 0 by simp [Trial.dist]]
      have := ih v (A.step s r)
      omega
    let i := (A.valid s r).choose
    have bad : v i ≠ r.page := fun eq => hit ⟨i,(A.valid s r).choose_spec.1,eq⟩
    have move : (follow A).step (v,s) r = (update v i r.page,A.step s r) :=
      by simp [follow,hit,i]
    rw [move]
    change Trial.dist v (update v i r.page) + _ ≤ _
    rw [single bad]
    have := copy (A.valid s r).choose_spec.2 bad
    have tail := ih (update v i r.page) (A.step s r)
    unfold i at *
    omega

private theorem prepend (g : Policy k M) {s t : M} {m : ℕ}
    (path : Play g false y s m t) (off : Run y xs d) :
    ∃ rs, cost g s rs = m + cost g t xs ∧ Run y rs d := by
  induction path with
  | nil => exact ⟨xs,by simp,off⟩
  | @cons u w r c miss hit _ _ ih =>
    obtain ⟨rs,eq,run⟩ := ih
    obtain ⟨i,loc,move⟩ := g.lazyMiss _ _ miss
    have one := single (a := g.view u) (i := i) (p := r.page) (fun e => miss ⟨i,loc,e⟩)
    refine ⟨r::rs,?_,?_⟩
    · rw [cost,move,one,eq]; omega
    · simpa [Trial.dist] using Run.step (a := y) hit run

def above (v : Cache k) := (∑ i, v i)+1
theorem below (v : Cache k) (i) : v i < above v :=
  Nat.lt_succ_of_le (Finset.single_le_sum (f := v) (by intros; omega) (Finset.mem_univ i))

theorem attack (hk : 0 < k) (g : Policy k M) (s : M) (v : Cache k) (n : ℕ) :
    ∃ rs d, Run v rs d ∧ d ≤ n ∧ (2*k-1)*n ≤ cost g s rs := by
  induction n generalizing s v with
  | zero => exact ⟨[],0,.nil _,le_rfl,by simp⟩
  | succ n ih =>
    let p := above v + above (g.view s)
    have fresh (i) : v i ≠ p := (lt_of_lt_of_le (below v i) (Nat.le_add_right _ _)).ne
    have absent (i) : g.view s i ≠ p :=
      (lt_of_lt_of_le (below (g.view s) i) (Nat.le_add_left _ _)).ne
    have bad : ¬∀ j ∈ Finset.univ, Safe g s (update v j p) (2*k-2) := by
      intro ok
      have := need g v p fresh s absent _ _ ok
      simp only [Finset.card_univ,Fintype.card_fin] at this
      omega
    unfold Safe at bad
    push Not at bad
    obtain ⟨j,_,m,t,play,large⟩ := bad
    obtain ⟨ys,d,run,small,high⟩ := ih t (update v j p)
    obtain ⟨rs,eq,off⟩ := prepend g play run
    obtain ⟨c,ok,le⟩ := transfer (a := v) off
    rw [single (fresh j)] at le
    exact ⟨rs,c,ok,by omega,by rw [Nat.mul_succ,eq]; omega⟩

theorem lower (hk : 0 < k) (A : Algorithm k M) (n : ℕ) :
    ∃ rs d, Schedule (empty k) rs d ∧ d ≤ k+n ∧
      (2*k-1)*n ≤ paid A A.start rs := by
  obtain ⟨rs,d,run,small,large⟩ :=
    attack hk (follow A) (dummy k,A.start) (dummy k) n
  obtain ⟨c,ok,le⟩ := startEmpty run
  have next := lazyCost A (dummy k) A.start rs
  have zero : debt (dummy k) (A.cache A.start) = 0 := by
    simp [A.init,debt,loads,charge,empty]
  rw [zero,Nat.add_zero] at next
  exact ⟨rs,c,ok,by omega,large.trans next⟩

#print axioms lower

/-- Existence of a deterministic online algorithm with real competitive
ratio c and some sequence-independent additive allowance. -/
def Achievable (k : ℕ) (c : ℝ) :=
  0 ≤ c ∧ ∃ (S : Type) (A : Algorithm k S) (B : ℝ),
    ∀ rs d, Schedule (empty k) rs d → (paid A A.start rs : ℝ) ≤ c*d+B

/-- Chrobak et al., §8, deterministic All-or-One Paging. -/
theorem exactRatio (k : ℕ) (hk : 0 < k) :
    IsLeast {c : ℝ | Achievable k c} (2*(k : ℝ)-1) := by
  have castC : ((2*k-1 : ℕ) : ℝ) = 2*(k : ℝ)-1 := by
    rw [Nat.cast_sub (by omega : 1 ≤ 2*k)]
    norm_num
  rw [← castC]
  constructor
  · refine ⟨by positivity,_,online k hk,0,?_⟩
    intro rs d path
    rw [add_zero]
    exact_mod_cast Paging.upper hk path
  · rintro c ⟨nonneg,S,A,B,cap⟩
    by_contra! lt
    have diff : 0 < ((2*k-1 : ℕ) : ℝ) - c := sub_pos.mpr lt
    obtain ⟨n,large⟩ := exists_nat_gt ((c*k+B)/(((2*k-1 : ℕ) : ℝ)-c))
    have big := (div_lt_iff₀ diff).mp large
    obtain ⟨rs,d,path,small,high⟩ := lower hk A n
    have lo : ((2*k-1 : ℕ) : ℝ)*n ≤ (paid A A.start rs : ℝ) := by exact_mod_cast high
    have le : (d : ℝ) ≤ (k : ℝ)+n := by exact_mod_cast small
    have hi := mul_le_mul_of_nonneg_left le nonneg
    linarith only [big,lo,cap rs d path,hi]

#print axioms exactRatio

end AllOrOne.Optimal
