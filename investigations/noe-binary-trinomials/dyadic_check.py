"""Verify that no prime covering of Noe's trinomials has period dividing 720720.

For each n >= 1, exhibit a residue of k modulo L for which 1+2^n+2^k
is coprime to 2^L-1. Adding multiples of L lets us take k > n.
Run with Python 3.8+ and its standard library.
"""

from math import gcd, isqrt, prod

M = 45045
L = 16 * M
EVEN_WITNESSES = {1: 405405, 2: 225225, 3: 585585, 4: 585585}


def check(condition, message):
    if not condition:
        raise ValueError(message)


def candidate_factors(v, k):
    """All possible covering primes must divide one of the four returned gcds.

    Write ord_p(2) = 2^u m with m dividing the odd number M. An odd-order
    prime cannot cover these k: M divides k, so 2^k = 1 mod p. Then coverage
    would give 2^(n-1) = -1 mod p, impossible in an odd-order group.

    When u >= 1, p divides B = 2^(M*2^(u-1))+1. Coverage gives
    2^n = x mod p for x = -1-2^k. If v >= u, where v is v_2(n)
    capped at 4, then x^M = 1 mod p. If v < u, then x^M has order
    exactly 2^(u-v), so x^(M*2^(u-v-1)) = -1 mod p.
    The same necessary conditions hold with the exponent -n.
    """
    check(k % M == 0, "the certificate requires k to be divisible by M")
    factors = []
    for u in range(1, 5):
        band_period = M << u
        band_modulus = (1 << (band_period // 2)) + 1
        target = -1 - (1 << (k % band_period))
        if v >= u:
            difference = pow(target, M, band_modulus) - 1
        else:
            difference = pow(target, M << (u - v - 1), band_modulus) + 1
        factors.append(gcd(difference, band_modulus))
    return factors


def prime_order_and_log(p, k):
    """Using trial division and one complete orbit, return ord_p(2) and the log."""
    check(p > 2 and all(p % q for q in range(2, isqrt(p) + 1)), "expected an odd prime")
    target = (-1 - pow(2, k, p)) % p
    value, order, logarithm = 1, 0, None
    while True:
        if value == target:
            logarithm = order
        value = (2 * value) % p
        order += 1
        if value == 1:
            return order, logarithm


def main():
    for v, k in EVEN_WITNESSES.items():
        check(candidate_factors(v, k) == [1, 1, 1, 1], "even-n certificate failed")
        print(f"min(v_2(n),4) = {v}: k = {k} escapes")

    # For odd n, coverage at c would give 2^n = -1-2^c. Coverage at n+c
    # gives 1 + 2^n(1+2^c) = 0, hence 2^(-n) = -1-2^c (all mod p).
    # The two covering primes could differ. Test the union of the possible
    # exponents at every such prime for compatibility under negation.
    c = 2 * M
    primes = (97, 2017, 8737)
    check(candidate_factors(0, c) == [1, 1, 1, prod(primes)], "odd-n gcds differ")
    residues = set()
    for p in primes:
        order, logarithm = prime_order_and_log(p, c)
        check(order % 16 == 0, "logarithm does not determine a residue modulo 16")
        if logarithm is not None:
            residues.add(logarithm % 16)
        print(f"p = {p}: order = {order}, log of -1-2^{c} = {logarithm}")
    check(residues.isdisjoint({(-r) % 16 for r in residues}), "compatible logs exist")
    print(f"Odd n: k = {c} or k = n+{c} escapes")
    print(f"Verified for every n and every period dividing {L}.")


if __name__ == "__main__":
    main()
