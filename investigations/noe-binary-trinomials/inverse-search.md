# Searching for a counterexample to Noe’s conjecture by choosing the factors first

GitHoobar, with OpenAI Codex · November 30, 2026

Write $T(n,k)=1+2^n+2^k$. To disprove Noe’s statement we need **one positive integer** $n$ for which $T(n,k)$ is composite for **every** $k>n$. We tried to construct the divisors first and solve for $n$. Two infinite families meet the first pair of divisibility requirements. Each family's smallest positive representative has a prime witness. A separate calculation shows that, for **every** row, any finite set of primes covering all its terms must contain a prime greater than 10,000. The conjecture remains open. [Original statement](https://oeis.org/A133832) · [Merged Lean statement](https://github.com/lefttosolve2/open-math-agents/pull/12637)

## Two families reconstructed from their divisors

Suppose the common period of a proposed cover is $4M$ with $M$ odd, and $n$ is twice an odd number. The [earlier counting argument](tower.md) singles out exponents $k=1+e$ where $e$ is even and $2e\equiv n\pmod M$. There are two such classes of $k$ modulo $4M$. Each needs a divisor.

We started with 41, whose order for base two is 20. If $n\equiv18\pmod{20}$ it divides $T(n,k)$ exactly when $k\equiv15\pmod{20}$. For the other class we tried primes with exactly two factors of two in the order of 2. Two matches were 313 (order 156) and 409 (order 204). Taking the least common multiple of the two orders gives the period in the table. Within each period, imposing $n\equiv18\pmod{20}$ and asking that both distinguished classes be covered gives the indicated row.

| Row | First exponent class and divisor | Second exponent class and divisor | A prime witness on the first row of the family |
|---|---|---|---|
| $n\equiv358\pmod{780}$ | $k\equiv375\pmod{780}$, divisor 41 | $k\equiv765\pmod{780}$, divisor 313 | $T(358,441)$ |
| $n\equiv478\pmod{1020}$ | $k\equiv495\pmod{1020}$, divisor 41 | $k\equiv1005\pmod{1020}$, divisor 409 | $T(478,523)$ |

For example, in the first row $M=195$, so $e\equiv179\pmod{195}$. Evenness gives $e\equiv374\pmod{390}$ and hence the two classes in the table. The divisibilities hold for every lift of both exponents. Lean checks those four infinite progressions and the two prime witnesses. The witnesses use repeated squaring. For $P=T(n,k)$ the verifier checks an element $a$ such that $a^{2^{n-1}}=-1\pmod P$. Every prime divisor of $P$ must then be at least $2^n+1$, and $(2^n+1)^2>P$ for these two inputs. [Lean certificates](InverseCandidates.lean)

## Trying a prime larger than 10,000

We also searched for factors of terms along $k=1+nu$, which turn into $1+X+2X^u$ at $X=2^n$. If $X$ has order $m$ modulo a prime $p$, then $p$ divides the resultant of the cyclotomic polynomial $\Phi_m(X)$ and $1+X+2X^u$. This supplies possible prime divisors before choosing $n$. We tested each actual congruence after factoring the resultant, since divisibility of the resultant alone does not select an $n$.

For $(m,u)=(10,3)$ and $(46,12)$ this gave 41 and 6,771,937. The compatible exponents satisfy $n\equiv165618\pmod{4232460}$. For every such $n$ the **whole progression** $k=1+n(58+115t)$ is covered. At even $t$, $58+115t\equiv12\pmod{46}$ and the larger prime divides the term. At odd $t$, $58+115t\equiv3\pmod{10}$ and 41 divides it. The verifier checks that the modular powers repeat as both $n$ and $t$ advance. Neither prime covers $k\equiv3\pmod{4232460}$ on these rows. This constructs an actual covering progression with a large divisor while leaving exponents outside it unresolved.

## Can a larger representative close a missing exponent class?

Take $n=358+780s$. The class $k\equiv3\pmod{780}$ escapes **every** prime divisor of $2^{780}-1$, since $\gcd(1+2^{358}+8,2^{780}-1)=1$. A larger representative of the same row can introduce new divisors. We tried to use those divisors to cover this entire missing class.

Here is a restriction on that construction. For every $s\ge0$ there are arbitrarily large $k\equiv3\pmod{780}$ such that every prime divisor $p$ of $T(358+780s,k)$ has $\operatorname{ord}_p(2^{780})>64$. The order bound applies regardless of the size of $p$.

Write $x=2^{358}$, $y=8$, $z=2^{780}$, and $k=3+780j$. Choose probes $j=bs+c$ with $b=0$ or $1$. For an order $d\le64$ work modulo $D=z^d-1$. With $h=c\bmod d$, the probe becomes $A+Cz^s$ where

$$
(A,C)=
\begin{cases}
(1+yz^h,x) & b=0,\\
(1,x+yz^h) & b=1 .
\end{cases}
$$

Any prime of order $d$ hitting that probe divides both $D$ and $A^d-(-C)^d$. Compute their gcd $g$. For each $r<d$, the test $\gcd(A+Cz^r,g)>1$ gives a possible class $s\equiv r\pmod d$. Conversely any prime in this final gcd has order dividing $d$ and hits the probe throughout that class. This avoids factoring $D$.

The verifier constructs these alternatives for 40 probes and uses the generalized Chinese remainder theorem to check that no integer $s$ satisfies them all. Thus for every $s$ at least one probe escapes. Adding any sufficiently large multiple of $\operatorname{lcm}(1,\ldots,64)$ to its $j$ makes $k>n$ while preserving the escape, including when the original probe index was negative. Such a term may have several prime factors of higher order. [Exact arithmetic verifier](inverse_search.py)

## A restriction that holds for every positive n

Suppose every $k>n$ is covered using primes at most 10,000. The prime 2 divides no term. For each odd prime $p$ in the pool, put $d_p=\operatorname{ord}_p(2)$. For fixed $n$, the congruence $2^k\equiv-1-2^n\pmod p$ gives at most one class of $k\pmod{d_p}$.

First discard primes that cannot be essential to any such cover. Let $L$ be the least common multiple of the current orders. For $q$ prime let $q^a$ be its exact power in $L$. If fewer than $q$ primes have $q^a\mid d_p$, remove all of them. To see why, take an exponent escaping the retained primes and consider its $q$ lifts separated by $L/q$. The retained classes are constant on those lifts. Each removed prime can hit at most one, since $L/q$ has additive order $q$ modulo its $d_p$. At least one lift escapes them all. A further shift by $L$ makes it arbitrarily large. Thus at every removal a full cover exists for the original pool precisely when one exists for the retained pool, with the same $n$. Repetition leaves 330 primes.

For these primes we used probes $k=bn+c$. For each probe the checker enumerates exactly the classes $r\pmod{d_p}$ with

$$
1+2^r+2^{(br+c)\bmod d_p}\equiv0\pmod p .
$$

A cover would require $n$ to satisfy at least one such congruence for every probe. The discovered list contains 139 probes. Starting with $n\equiv0\pmod1$, the checker branches on each compatible alternative for a required probe, merges its congruence, and drops probes already guaranteed by the merged class. Every branch reaches incompatible congruences. This rules out a cover for the reduced pool, and the removal argument restores the result for the full pool. Probe exponents can always be shifted above $n$ by a common period.

In particular, **for every positive $n$ there are arbitrarily large $k$ for which $T(n,k)$ has no prime factor at most 10,000**. Finding a prime among the escaping terms, or constructing one row whose escaping terms are all composite, remains the central unresolved step. The two covering exclusions use exact Python arithmetic. The Lean file verifies the divisibilities and primality results in the table. The probe lists serve as certificates and replaying them requires no search solver. We make no claim of priority for the primes or the exclusions. [Probe list](inverse-probes.json) · [Verifier](inverse_search.py)

## Reproduction

Run from this directory, using Python 3.8 or newer and the pinned Lean environment described in the [investigation README](README.md).

```sh
python3 inverse_search.py
bash verify.sh /path/to/prepared/formal-conjectures
```
