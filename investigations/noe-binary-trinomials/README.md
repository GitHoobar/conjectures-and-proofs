# Noe’s binary-trinomial conjecture and transform primes

**GitHoobar, with OpenAI Codex · November 30, 2026. Open investigation.**

T. D. Noe asked in 2007 whether for every positive integer $n$ there is a larger integer $k$ for which $1+2^n+2^k$ is prime. We have a working polynomial multiplier over one such prime and a Lean-checked route from a finite covering certificate to a disproof. We have found neither a complete cover nor a proof of prime existence for every $n$. [Original conjecture](https://oeis.org/A133832) · [Merged Lean statement](https://github.com/lefttosolve2/open-math-agents/pull/12637)

## Use a prime from the sequence

Take $n=12$ and $k=13$. This gives $p=12289$, a modulus used for polynomial arithmetic in the NewHope design. In our implementation, 1331 has multiplicative order 4096 modulo $p$. Its powers give all the roots needed for a radix-two number-theoretic transform up to length 4096. For example, coefficients are supplied starting with the constant term. [NewHope specification, §1.1](https://newhopecrypto.org/data/NewHope_2020_04_10.pdf) · [Multiplier](ntt.py)

```sh
python3 ntt.py 1,2,3 4,5
# [4, 13, 22, 15]
python3 transform_parameters.py 18
# p=786433  n=18  k=19  length=262144  root=125
python3 ntt.py --exponent 18 100000,-3,20 7,8,90000
# [700000, 13546, 60864, 516593, 227134]
python3 check_ntt.py
```

The first command computes $(1+2x+3x^2)(4+5x)$ over the field. The implementation pads the inputs, applies a forward transform to each, multiplies corresponding values, and applies the inverse transform. This takes $O(N\log N)$ modular operations for padded length $N$. The default parameters support ordinary products of up to 4096 output coefficients, with coefficients reduced modulo 12289. For a different transform length, the parameter finder tests the admissible upper exponents in order, uses exact trial division on at most 32-bit candidates, and returns a field element of the required order. A failed bounded search reports the word-size limit. The 18-bit exponent example supports 262144 coefficients. [Parameter finder](transform_parameters.py) The tests compare complete products with direct multiplication, including a 2048-by-2049 coefficient product, and round-trip every supported transform length. The NewHope designers used the modulus before this investigation. The Python implementation here performs standalone polynomial arithmetic.

The application extends to every prime of the conjectured form. The identity $p-1=2^n(1+2^{k-n})$ and cyclicity of the nonzero elements of the field give a root of exact order $2^n$. Lean proves this implication, the primality of 12289 and the order of 1331. Noe’s conjecture would give such a three-bit prime for each prescribed transform length. It gives no bound on the modulus size for a given length. [Lean certificate for the field parameters](TransformPrimes.lean)

## Trying to refute the whole conjecture

Write $T(n,k)=1+2^n+2^k$. Fix $L>0$ and $D=2^L-1$. Suppose there is a row $a$ such that $\gcd(T(a,r),D)>1$ for **every** residue $0\le r<L$. Set $n=a+L$. For every $k>n$, a prime factor of this gcd at $r=k\bmod L$ divides $T(n,k)$, because $2^L\equiv1$ modulo the factor. The factor is at most $D<T(n,k)$, so every term is composite. Lean checks that this certificate refutes the exact merged proposition. It also checks the other direction of the research challenge: an affirmative answer would give arbitrarily large primes with exactly three binary ones. The proof takes the middle exponent $n$ larger than a supplied bound, which forces the prime to exceed that bound. [Lean certificate interface](Certificate.lean) · [Wagstaff on primes of low binary weight](https://www.cerias.purdue.edu/assets/pdf/bibtex_archive/2001-33.pdf)

A direct scan computes the gcd with the entire $D$, so there is no cutoff on the prime factors it considers. Rotating all three exponents by $-a$ modulo $L$ multiplies the term by a unit modulo $D$ and exchanges the rows $a$ and $-a$. The scan can therefore stop at $L/2$. A separate certificate rules out **all** covers whose prime orders divide 720720, for every possible $n$. For odd $n$, at least one of the two residues $k=90090$ and $k=n+90090$ escapes. The even case uses one explicit residue for each of four classes of $n$. Escaping means coprimality to $D$; primality of the resulting integer remains undetermined. [Direct search](period_search.cpp) · [Exact period certificate and derivation](dyadic_check.py)

The [factor-first investigation](inverse-search.md) constructs two candidate rows, certifies the primes that rule them out, and gives a reproducible obstruction to covering any row using only primes up to 10,000.

## Two restrictions on any cover

* **An infinite family of periods fails.** Let $m=2h+1$ be odd. For every $n>0$ and $t\ge0$, choose $k=1+n(h+1)+tnm$. Then $T(n,k)$ is coprime to $2^{nm}-1$. Indeed, for any prime factor of this modulus put $x=2^n$ and $y=x^{h+1}$. We have $y^2=x$ and $y^m=1$, so the trinomial is $(1+y)^2$. It cannot vanish: $-1$ has order two in this odd characteristic. Consequently every finite cover needs some period with a higher power of two dividing it than divides $n$. The accompanying note gives a further necessary count of prime factors at successive powers of two. [Lean proof](PeriodObstruction.lean) · [Counting argument](tower.md)
* **Odd rows require three distinct primes in particular residue classes.** For $n=2s+1$, a cover must hit the exponent classes $2n+1$, $1-n$, and $s$ modulo its common period. Put $z=2^s$, $x=2z^2$, $P(X)=2X^2+X+1$, and $Q(X)=X^2+X+2$. After multiplying by a power of two when necessary, the three tests give $P(x)$, $Q(x)$, and $P(z)$. Algebraic identities rule out a shared odd prime divisor of any two. The discriminant is $-7$, and reduction modulo seven rules out seven itself. Quadratic reciprocity puts each of the three primes in $\{1,2,4\}$ modulo seven. Lean verifies this directly from the hypothesis that every $k>n$ is covered. [Lean proof](OddCover.lean)

For a fast period test, set $T_0=2$, $T_1=-1$, and $T_{j+2}=-T_{j+1}-2T_j$. A prime hitting either of the first two polynomial tests must divide $G=\gcd(2^L-1,T_L-2)$. The roots of $Y^2+Y+2$ have sum $-1$ and product $2$, so their power sums satisfy this recurrence. At a prime hitting a test, both roots belong to the subgroup generated by $2$. Their $L$th powers therefore sum to $2$. At $L=2^{23}$ exact arithmetic gives $G=40{,}894{,}467=3\cdot13{,}631{,}489$. Only the second prime belongs to the allowed residue classes modulo seven. Two distinct eligible primes are already necessary for every row. This excludes every common period dividing $2^{23}$. [Lean trace identity](Trace.lean) · [Exact arithmetic check](trace_filter.cpp)

These restrictions address finite covering sets. The full negative answer would require an actual cover, or another argument proving every larger exponent composite for a single row. The full positive answer would require prime existence even on rows where all these covering arguments fail. Published work on Sierpiński and dual Sierpiński numbers gives context for reversing exponent classes in a finite cover. The statement checked here keeps the lower exponent $n$ fixed throughout. [Filaseta, Finch and Kozek](https://www.kurims.kyoto-u.ac.jp/EMIS/journals/INTEGERS/papers/i61/i61.pdf)

## Reproduce the checks

Run these commands in this directory. The Lean script uses the Formal Conjectures checkout at commit `9097e2f90e66d2f6244209cb1c07f7120d17ec53` with its Mathlib cache prepared. It accepts the merged statement as an optional second argument or downloads it by commit, verifies its Git blob hash, checks the research lemmas, and audits their axioms. The upstream conjecture has a proof placeholder. The audited lemmas use its proposition as a type and do not depend on its placeholder as an axiom.

```sh
bash verify.sh /path/to/prepared/formal-conjectures
python3 dyadic_check.py
python3 check_ntt.py
c++ -O3 -std=c++17 period_search.cpp -lgmpxx -lgmp -o period_search
./period_search 360 2520 20160 55440
c++ -O3 -std=c++17 trace_filter.cpp -lgmpxx -lgmp -o trace_filter
./trace_filter 8388608
```

The C++ programs require GMP development headers and libraries. On macOS with Homebrew, add the include and library directories reported by `brew --prefix gmp` to the compiler search paths. The finite period computations are independently executable arithmetic checks. The Python transform is tested against direct arithmetic. The Lean checks cover the mathematical statements identified above.
