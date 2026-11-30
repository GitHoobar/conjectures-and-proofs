"""Find a three-bit prime and transform root using exact 32-bit arithmetic."""
import argparse
from math import isqrt
from typing import NamedTuple


class Parameters(NamedTuple):
    exponent: int
    upper_exponent: int
    modulus: int
    root: int

    @property
    def length(self):
        return 1 << self.exponent


DEFAULT = Parameters(12, 13, 12289, 1331)


def find_parameters(exponent, word_bits=32):
    """Return the first admissible k in this word size, or None if there is none."""
    if not 1 <= word_bits <= 32 or exponent < 1:
        raise ValueError("the middle exponent must be positive and word_bits must be 1..32")
    for k in range(exponent + 1, word_bits):
        p = 1 + (1 << exponent) + (1 << k)
        if any(p % d == 0 for d in range(3, isqrt(p) + 1, 2)):
            continue
        length = 1 << exponent
        # In this prime field some unit has exact order 2^exponent.
        odd_part = (p - 1) // length
        for base in range(2, p):
            root = pow(base, odd_part, p)
            if pow(root, length // 2, p) == p - 1:
                return Parameters(exponent, k, p, root)
    return None


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("exponent", type=int, help="request a transform of length 2^exponent")
    parser.add_argument("--word-bits", type=int, default=32)
    args = parser.parse_args()
    try:
        result = find_parameters(args.exponent, args.word_bits)
    except ValueError as exc:
        parser.error(str(exc))
    if result is None:
        parser.exit(1, f"No prime of this form for n={args.exponent} within {args.word_bits} bits.\n")
    print(f"p={result.modulus}  n={result.exponent}  k={result.upper_exponent}  "
          f"length={result.length}  root={result.root}")
