# Which primes can cover the remaining exponents?

Fix the middle exponent $n\ge1$ in Noe’s binary trinomial $1+2^n+2^k$. Suppose a finite set of odd primes covers every $k>n$, meaning that at least one of the primes divides each trinomial. Take $L$ to be a common multiple of their multiplicative orders of $2$. Write $L=2^t M$ with $M$ odd, put $v=v_2(n)$, and set $x=2^n$. [Original conjecture](https://oeis.org/A133832)

For each $r\ge1$, define

$$
H_r=(1+x)^{2^r}+(4x)^{2^{r-1}}.
$$

Let $b_r$ count the distinct primes $p\mid H_r$ for which $\operatorname{ord}_p(2)$ divides $L$ and has 2-adic valuation $v+r$. A cover requires $t>v$ and

$$
\sum_{r=1}^{t-v}\frac{b_r}{2^r}\;\ge\;1.
$$

**Choose the exponents.** By the Chinese remainder theorem choose $e_0>n$ such that $2^v\mid e_0$ and $2e_0\equiv n\pmod M$. Take $e_j=e_0+j2^v M$ and test $k_j=1+e_j$. For every $j$, $M$ divides $2e_j-n$, and $v_2(2e_j-n)=v$.

**Locate a possible prime divisor.** Write $\operatorname{ord}_p(2)=2^u m$ with $m\mid M$. If $u\le v$, then $y=2^{e_j}\pmod p$ has odd order and $y^2=x\pmod p$. The trinomial at $k_j$ equals $(1+y)^2\pmod p$. It cannot vanish because $-1$ has order two modulo an odd prime. This proves $t>v$.

If $u>v$, put $r=u-v$. The element $2^{2e_j-n}$ has exact order $2^r$, since $m\mid 2e_j-n$. If $p$ divides the trinomial, $2^{e_j+1}\equiv -(1+x)\pmod p$. Squaring and dividing by $4x$ gives

$$
2^{2e_j-n}\equiv \frac{(1+x)^2}{4x}\pmod p.
$$

Raising to $2^{r-1}$ gives $-1\pmod p$. Clearing the denominator proves $p\mid H_r$.

**Count the exponents one prime can cover.** As $j$ increases by one, $2^{e_j+1}$ is multiplied by $2^{2^v M}$, whose order modulo $p$ is exactly $2^r$. It can equal the fixed target $-(1+x)$ at most once in each block of $2^r$ successive indices. Among $0\le j<2^{t-v}$, this prime covers at most a fraction $2^{-r}$. Summing those fractions gives the displayed inequality.

The $H_r$ are pairwise coprime. Write $A=(1+x)^2$ and $B=4x$. These are coprime and $H_r=A^{2^{r-1}}+B^{2^{r-1}}$ is odd. If $p\mid H_r$ and $s>r$, repeated squaring gives $H_s\equiv 2B^{2^{s-1}}\not\equiv0\pmod p$.

At the first possible width, $t=v+1$, a cover therefore needs **two distinct** eligible prime divisors of $H_1=x^2+6x+1$. Every prime divisor of this odd integer admits a square root of $2$, since $(x+3)^2=H_1+8$.

**Verification scope.** The counting inequality and its consequences above are a written proof. The Lean theorem `Noe.escape` verifies the odd-order square argument for periods of the form $n(2h+1)$. The separate Python certificate verifies that every period dividing 720,720 admits an escape for every $n$. Noe’s conjecture remains open. [Lean theorem](PeriodObstruction.lean) · [Period certificate](dyadic_check.py)
