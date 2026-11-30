"""Replay the two covering obstructions using Python's standard library."""
import json
from math import gcd, isqrt
from pathlib import Path


def factor_powers(n):
    """Return the maximal power of each prime dividing n."""
    powers = {}
    q = 2
    while q * q <= n:
        while n % q == 0:
            powers[q] = powers.get(q, 1) * q
            n //= q
        q = 3 if q == 2 else q + 2
    if n > 1:
        powers[n] = n
    return powers


def retained_primes(bound):
    orders = {}
    for p in range(3, bound + 1, 2):
        if any(p % q == 0 for q in range(3, isqrt(p) + 1, 2)):
            continue
        d = p - 1
        for q in factor_powers(d):
            while d % q == 0 and pow(2, d // q, p) == 1:
                d //= q
        orders[p] = d

    while True:
        highest = {}
        for d in set(orders.values()):
            for q, power in factor_powers(d).items():
                highest[q] = max(highest.get(q, 1), power)
        for q, power in sorted(highest.items()):
            group = [p for p, d in orders.items() if d % power == 0]
            if len(group) < q:
                for p in group:
                    del orders[p]
                break
        else:
            return orders


def compatible(clauses, a=0, modulus=1):
    """Can one integer satisfy a member of every disjunction of congruences?"""
    pending = []
    for clause in clauses:
        possible = [(r, d) for r, d in clause if (r - a) % gcd(d, modulus) == 0]
        if not possible:
            return False
        if all(modulus % d for _, d in possible):
            pending.append(possible)
    if not pending:
        return True
    for r, d in min(pending, key=len):
        g = gcd(modulus, d)
        quotient = d // g
        scale = (r - a) // g * pow(modulus // g, -1, quotient) % quotient
        if compatible(pending, a + modulus * scale, modulus * quotient):
            return True
    return False


def minimal_classes(classes):
    kept = []
    for r, d in sorted(classes, key=lambda pair: (pair[1], pair[0])):
        if not any(d % e == 0 and r % e == s for s, e in kept):
            kept.append((r, d))
    return kept


def check_large_factor():
    # For k=1+n(58+115t), each prime covers one parity of t.
    n, step = 165618, 4232460
    for parity, p in ((0, 6771937), (1, 41)):
        k = 1 + n * (58 + 115 * parity)
        if any(p % q == 0 for q in range(2, isqrt(p) + 1)):
            raise ValueError(f'{p} is composite')
        if pow(2, step, p) != 1 or pow(2, 230*n, p) != 1:
            raise ValueError(f'The proposed exponents do not repeat modulo {p}')
        if (1 + pow(2, n, p) + pow(2, k, p)) % p:
            raise ValueError(f'The proposed base term has no factor {p}')
        if (1 + pow(2, n, p) + 8) % p == 0:
            raise ValueError(f'The proposed escape is covered by {p}')
    print('The 165618 + 4232460s family covers both parities on the selected progression.')


def check_small_primes():
    orders = retained_primes(10000)
    cycles = {}
    for p, d in orders.items():
        cycle = [1]
        for _ in range(1, d):
            cycle.append(2 * cycle[-1] % p)
        cycles[p] = cycle
    probes = json.loads(Path(__file__).with_name('inverse-probes.json').read_text())
    clauses = []
    for b, c in probes:
        options = set()
        for p, cycle in cycles.items():
            d = len(cycle)
            for r, x in enumerate(cycle):
                if (1 + x + cycle[(b*r + c) % d]) % p == 0:
                    options.add((r, d))
        clauses.append(minimal_classes(options))
    if compatible(clauses):
        raise ValueError('The global probe certificate leaves a possible row')
    print(f'All rows escape primes up to 10000 ({len(orders)} retained primes, {len(probes)} probes).')


def check_family():
    z, x, y = 2**780, 2**358, 8
    # The two lists give offsets for j=c and j=s+c respectively.
    offsets = (
        (2, -2, -4, 5, -5, 7, -7, 8, -9, -10, 11, -12, 13, -13, -14, -16, 17, -23, -25, 28),
        (1, 2, -2, -4, 5, -5, 6, 7, -7, -8, -9, 10, 11, -14, 16, 17, 20, -20, -22, -29),
    )
    moduli = {d: z**d - 1 for d in range(1, 65)}
    clauses = []
    for b, values in enumerate(offsets):
        for c in values:
            options = set()
            for d, modulus in moduli.items():
                shifted = y * pow(z, c % d, modulus) % modulus
                A, C = (1 + shifted, x) if b == 0 else (1, x + shifted)
                g = gcd(pow(A, d, modulus) - pow(-C, d, modulus), modulus)
                if g == 1:
                    continue
                power = 1
                for r in range(d):
                    if gcd(A + C * power, g) > 1:
                        options.add((r, d))
                    power = power * z % g
            clauses.append(minimal_classes(options))
    if compatible(clauses):
        raise ValueError('The family probe certificate leaves a possible lift')
    print('Every row 358 + 780s has an exponent 3 mod 780 escaping induced orders up to 64.')


if __name__ == '__main__':
    check_large_factor()
    check_small_primes()
    check_family()
