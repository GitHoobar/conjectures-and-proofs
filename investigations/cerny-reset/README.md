# How do you prove that a reset sequence is the shortest possible?

A binary shift register remembers its last $d$ inputs. After $d$ presses its entire initial state has been overwritten. After $d-1$, one old bit remains. This two-sentence argument proves its shortest reset length is exactly $d$.

We studied a certificate that lists sets of possible states. For every positive $d$, **the smallest valid table for this register has exactly $2^d-1$ rows**. That is also the sharp worst case across finite binary-input controllers for certifying a true lower bound of $d$ presses. For a 20-bit register the minimum is **1,048,575 rows**. This is exponential in reset length and one fewer than the number of explicit register states. [Lean proof of the sharp bound](ShiftRegister.lean)

**Why that exact number?** After $j<d$ presses, different $j$-bit histories leave disjoint sets of possible register states. Each history must still have a row of its own. Its weight must be exactly $d-j$, since another $d-j$ presses overwrite the register and the table must sustain the original claim of $d$. Histories of different lengths therefore cannot share a row either. Counting the histories gives $1+2+4+\cdots+2^{d-1}=2^d-1$. Conversely, for *any* binary controller with the claimed lower bound, listing the possible states after each such history gives a valid table of that size. The concise symbolic proof above explains why the bound applies specifically to the explicit table format.

## What was known, and what this proof adds

Gusev, Maslennikova and Pribavkina give the same shift register as a binary de Bruijn automaton. In §2.1, in the proof of Theorem 1, they identify the full image after a word $u$ as all width-$d$ strings ending in $u$, for $|u|≤d$. Their formula gives the reset threshold and immediately implies that there are exactly $2^d-1$ distinct nonsingleton full images. Reversing the order of the stored bits gives the register used in our Lean file. [2013 paper, §2.1](https://arxiv.org/pdf/1305.0336#page=3)

The extra quantifier in our theorem is **over every valid table**. A row can use a strict subset of a reachable image, and multiple transitions can point to the same row. Counting full images alone leaves open whether those freedoms save rows. The proof shows why they cannot on this register. The row must survive its history, and its weight is forced by the remaining reset length. The theorem counts rows in the certificate. The generator can emit larger valid tables. [Table definition](ResetCertificate.lean) · [Exact minimum and matching upper bound](ShiftRegister.lean)

We searched the automata and verification literature on December 1, 2026 using the terms *de Bruijn automaton*, *reset threshold*, *shortest synchronizing word*, *subset pruning*, *antichain*, and *lower-bound certificate*, including combinations with *shift register* and *certificate size*. The closest algorithmic work uses subset inclusion to prune shortest-reset-word searches. Antichain methods represent families of state sets in automata verification. Optimal-planning research also gives machine-checked lower-bound certificates using pseudo-Boolean circuits and cutting-planes proofs. We found no earlier statement minimizing the number of rows under the particular rule defined here. This search leaves historical priority open. [Subset search, Algorithm 1](https://kot.rogacz.com/Publications/Kisielewicz2015ComputingTheShortest.pdf#page=5) · [Antichains in automata verification](https://lsv.ens-paris-saclay.fr/~doyen/papers/antichains-universality-cav06.pdf) · [Formal planning certificates](https://isa-afp.org/entries/Lower_Bound_Certificates_Planning.html)

## When the reset length stays fixed

For every number of buttons $k ≥ 2$, there is a machine that resets in two presses and whose smallest lower-bound table in the format below has **exactly $k+1$ rows**. The reset length stays fixed while the amount of evidence this format requires grows without bound.

Give the machine states $(i,b)$, where $i$ is a button label and $b$ is a bit. Pressing button $a$ replaces the state with $(a, [i ≠ 0])$. One press leaves two possible states, since the original label could be zero or nonzero. After two presses the state depends only on the two buttons. This holds for any starting state, and every state can be reached by choosing the two buttons appropriately.

Why so many rows? After button $a$, a table must still exhibit two possible states. Its only possible witness is the pair with first coordinate $a$. Different buttons give disjoint pairs. Those $k$ rows each collapse in one more press, so the initial two-press claim requires its own row. Conversely, those $k$ pairs and the full state set form a valid table. The lower bound applies to explicit tables of state sets. The preceding symbolic argument describes the whole family in a paragraph.

## A familiar example with a longer reset

Imagine a controller with four possible internal states and two buttons. Button A rotates the states in the order 0, 1, 2, 3, 0. Button B sends state 3 to 0 and leaves the other states alone. Press **BAAABAAAB**. From any starting state the controller ends at 0. How can you convince someone that eight presses could never suffice?

This example belongs to Černý's classical family. The open conjecture asks whether *every* synchronizing machine with $n$ states has a reset sequence of length at most $(n-1)^2$. A reset sequence lets a tester put a finite-state system into a known state even when its initial state cannot be observed. The example and its minimum of nine presses are known. [Černý's 1964 paper](https://dml.cz/handle/10338.dmlcz/126647) · [Applications to model-based testing and codes](https://drops.dagstuhl.de/entities/document/10.4230/LIPIcs.ESA.2022.85) · [LeftToSolve problem](https://lefttosolve.com/p/CernyConjecture.cerny_conjecture)

## A checkable lower bound

Each row claims that its states need at least the specified number of inputs to merge. There are two local checks. A row must contain two distinct states. For a row claiming at least $d>1$ inputs, **every** button must send its states to an image containing a listed row of weight at least $d-1$. For instance, A takes states {0,1,2} to {1,2,3}, and B leaves {0,1,2} alone. Both outcomes contain a row of weight at least seven.

| Minimum presses | Possible states |
| ---: | --- |
| 1 | 0, 3 |
| 2 | 2, 3 |
| 3 | 1, 2 |
| 4 | 0, 1 |
| 5 | 1, 3 |
| 6 | 0, 2 |
| 7 | 1, 2, 3 |
| 8 | 0, 1, 2 |
| 9 | 0, 1, 2, 3 |

One input can lower the surviving claim by at most one. After eight inputs, the last row still guarantees at least two possible states. The explicit nine-input word supplies the matching upper bound.

## What the general theorem says

- **Soundness.** On any machine, a valid row of weight $d$ rules out every reset word shorter than $d$.
- **Completeness.** For every finite synchronizing machine, each true positive lower bound admits such a finite table. To see why, give each subset containing at least two states the length of its shortest merging word. A button followed by a shortest word for its image is also a word for the original subset. This proves the required local inequalities. The full table may be exponentially large.
- **Size.** On a synchronizing machine, a table certifying $d$ needs at least $d$ rows. Following any reset word from a row of weight $d$ forces a visit to every integer weight from $d$ down to one, possibly with other visits in between. The nine-row example attains this minimum. The two-press family shows that the minimum can also exceed the reset length by an arbitrarily large amount.

Our work here is the Lean formalization, the executable generator, the explicit witnesses, and the table-size bounds. Shift registers, Černý's family, and subset searches are established ideas. Priority for the table-size observations has not been established. A disproof of the full conjecture would require a synchronizing machine with a valid lower bound **strictly greater** than $(n-1)^2$. An affirmative proof would require the bound for every machine. [Lean source](ResetCertificate.lean) · [Prior work on subset search](https://arxiv.org/abs/1203.2822)

## Source and verification

The upstream Lean target quantifies over every DFA with a finite state type and assumes a reset word exists. Its conclusion uses one common destination for every starting state and the quadratic bound on the word length. Arbitrary alphabets do not strengthen the classical finite-alphabet problem here. Restricting to the finitely many letters of any existing reset word preserves synchronization, and any shorter word over that alphabet works in the original machine. [Upstream statement](https://github.com/google-deepmind/formal-conjectures/blob/9097e2f90e66d2f6244209cb1c07f7120d17ec53/FormalConjectures/Wikipedia/CernyConjecture.lean) · [Upstream reset definition](https://github.com/google-deepmind/formal-conjectures/blob/9097e2f90e66d2f6244209cb1c07f7120d17ec53/FormalConjecturesForMathlib/Computability/DFA.lean)

On December 1, 2026 (India time), the LeftToSolve API listed the main conjecture as open with no accepted solution. A GitHub title search found seven open PRs on related reductions. We inspected each PR's Git head for the exact main proof path. All seven lacked it. This is a point-in-time search. The general problem has substantial prior work. [Problem record](https://lefttosolve.com/api/problems/CernyConjecture.cerny_conjecture) · [2026 study of reductions](https://www.sciencedirect.com/science/article/pii/S0195669826000569)

Run the following from this directory with a prepared checkout of `google-deepmind/formal-conjectures` at `9097e2f90e66d2f6244209cb1c07f7120d17ec53`.

    bash verify.sh /path/to/formal-conjectures

To try a small controller, add a JSON file path as a second argument. Each list in `buttons` gives one button's destination for each starting state, numbered from zero. The default input is the four-state example.

    {"states":4,"buttons":[[1,2,3,0],[0,1,2,0]]}

The generator uses breadth-first search on nonempty subsets, so memory grows exponentially in the number of states. It emits a reset word and a lower-bound table as Lean source. Lean checks the word, the table and the matching lengths independently of the Python search. The shift-register theorem is proved symbolically for all register widths. [Generator](certify_reset.py) · [Verification script](verify.sh)

For a cross-check, a separate forward search agreed with the generator on all 729 labeled three-state, two-button machines. It found 549 synchronizing machines and 180 with no reset word. Lean also checked generated proofs for a one-state machine with an empty alphabet and a machine that resets in one press. Increasing the known four-state example's nine-press claim to ten made Lean reject its table.
