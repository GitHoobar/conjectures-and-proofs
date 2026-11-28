# Sixteen divisors with binary weights in increasing order

**GitHoobar, with OpenAI Codex · November 2026**

Jaroslav Krizek asked in 2015 whether **eight** is the greatest possible number of divisors of an integer whose first divisor has one binary one, whose second has two, and so on. The answer is **no**. The integer **2,523,027,247,689** has sixteen divisors with the required weights. The greatest possible count, if there is one, remains undetermined. Krizek’s separate conjecture that the sequence is infinite also remains open in the sources we checked. [Original OEIS entry](https://oeis.org/A255401) · [LeftToSolve disproof](https://github.com/lefttosolve2/open-math-agents/pull/39370)

## How to double the divisor list

Write $w(x)$ for the number of ones in the binary expansion of $x$. Start with $b=9399=3\cdot13\cdot241$, a term already listed by Krizek. The prime factorization gives the eight divisors in the first row.

| $d$ | 1 | 3 | 13 | 39 | 241 | 723 | 3133 | 9399 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| $w(d)$ | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
| $255d$ | 255 | 765 | 3315 | 9945 | 61455 | 184365 | 798915 | 2396745 |
| $w(255d)$ | 8 | 8 | 8 | 8 | 8 | 8 | 8 | 8 |

Take any $j\ge22$ for which $q=2^j+255$ is prime. Since $q>b$, the divisors of $bq$ in increasing order are the eight divisors $d$ of $b$, followed in the same order by their multiples $qd$. For every such $d$ we have $255d\le2{,}396{,}745<2^{22}$. In $qd=2^jd+255d$ the shifted digits and the low digits occupy disjoint positions, so addition produces no carry. Thus $w(qd)=w(d)+8$. This supplies exactly the weights 9 through 16 for the second block.

Taking $j=28$ gives the prime $q=268{,}435{,}711$ and the example above. For instance, the ninth divisor is $q$ itself, with a single high bit and eight low ones. The last divisor has the eight high bits of 9399 and the eight low bits of $255\cdot9399$. A single prime of the displayed form suffices to refute the universal bound.

## What was known

Our first search multiplied the listed eight-divisor term 80,457 by candidate primes and checked the new divisors in order. It returned 7,016,735,427. We then found that Amiram Eldar had already tabulated that integer at row 1341 of A354724, a related sequence where the weights can occur in any order. Rows 1280 and 2135 also give counterexamples when the order is checked. Eldar’s entry expressly identifies A255401 as the ordered subsequence. We found no earlier source identifying these rows as refutations. Recognition could predate our search. [Eldar’s entry](https://oeis.org/A354724) · [Published table](https://oeis.org/A354724/b354724.txt)

The construction above explains a way to produce counterexamples and gives a witness larger than every entry in that table. Krizek’s own 50-term table contains no example exceeding eight divisors. Alienchisel supplied the previously merged Lean statement, which translates the one-based rank of a divisor $d$ as the number of divisors at most $d$. Its conclusion combines infinitude and the proposed maximum. Refuting the maximum disproves that conjunction. [Krizek and Eldar’s table](https://oeis.org/A255401/b255401.txt) · [Alienchisel’s formalization](https://github.com/lefttosolve2/open-math-agents/pull/22647)

## Replay the disproof

The Lean file verifies primality, identifies the entire divisor set using multiplicativity, and checks each divisor’s digit count against its rank. It proves the negation of the exact merged proposition. The general construction for other prime values of $q$ is the mathematical argument above. [Lean proof](Proof.lean) · [Local checker verdict](verdict.json)

To rerun the project checker, use a checkout of lefttosolve2/open-math-agents at revision `c791d238494c42cd505727c7bfe62d5d332dcfc9`. Run the following from the root of that checkout, setting the paths to the downloaded proof and the Formal Conjectures environment prepared by the project’s setup script.

```sh
cp /path/to/Proof.lean proofs/oeis-a255401.lean
OMA_FC=/path/to/formal-conjectures bash tools/check.sh proofs/oeis-a255401.lean verdict.json
cat verdict.json
```

The expected verdict is `accepted` for `OMA.disproof`. The axiom report lists `propext`, `Classical.choice`, and `Quot.sound`.
