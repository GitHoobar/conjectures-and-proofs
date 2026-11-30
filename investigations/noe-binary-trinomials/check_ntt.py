"""Compare the transform implementation against direct polynomial multiplication."""
from random import Random

from ntt import multiply, transform
from transform_parameters import DEFAULT, find_parameters

MODULUS = DEFAULT.modulus


def direct(a, b, modulus=MODULUS):
    if not a or not b:
        return []
    coefficients = [0] * (len(a) + len(b) - 1)
    for i, x in enumerate(a):
        for j, y in enumerate(b):
            coefficients[i + j] += x * y
    return [c % modulus for c in coefficients]


def check():
    rng = Random(133832)
    for exponent in range(13):
        a = [rng.randrange(MODULUS) for _ in range(1 << exponent)]
        if transform(transform(a), inverse=True) != a:
            raise AssertionError(f"round trip failed at length {len(a)}")
    for m, n in [(0, 2), (1, 1), (3, 5), (32, 33), (256, 257),
                 (1024, 1024), (2048, 2049)]:
        a = [rng.randrange(-2 * MODULUS, 2 * MODULUS) for _ in range(m)]
        b = [rng.randrange(-2 * MODULUS, 2 * MODULUS) for _ in range(n)]
        if multiply(a, b) != direct(a, b):
            raise AssertionError(f"product mismatch for lengths {m}, {n}")
    if find_parameters(12) != DEFAULT or find_parameters(16) is not None:
        raise AssertionError("unexpected 32-bit prime search result")
    params = find_parameters(18)
    if params is None or params.modulus != 786433 or pow(params.root, params.length // 2, params.modulus) != params.modulus-1:
        raise AssertionError("incorrect alternative field parameters")
    a, b = [100000, -3, 20], [7, 8, 90000]
    if multiply(a, b, params) != direct(a, b, params.modulus):
        raise AssertionError("product mismatch with generated field parameters")
    try:
        multiply([1] * 4096, [1, 2])
    except ValueError:
        pass
    else:
        raise AssertionError("accepted an oversize product")
    print("All 13 transform lengths round-trip; products agree through 4096 coefficients.")


if __name__ == "__main__":
    check()
