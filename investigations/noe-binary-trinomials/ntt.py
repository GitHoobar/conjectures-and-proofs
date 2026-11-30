"""Multiply polynomials over a three-bit prime field. Coefficients are low degree first."""
import argparse

from transform_parameters import DEFAULT, find_parameters


def transform(values, inverse=False, parameters=DEFAULT):
    """Return the forward or inverse radix-2 number-theoretic transform."""
    modulus = parameters.modulus
    length = len(values)
    if length < 1 or length > parameters.length or length & (length - 1):
        raise ValueError(f"transform length must be a power of two from 1 to {parameters.length}")
    result = [v % modulus for v in values]
    j = 0
    for i in range(1, length):
        bit = length >> 1
        while j & bit:
            j ^= bit
            bit >>= 1
        j ^= bit
        if i < j:
            result[i], result[j] = result[j], result[i]

    root = pow(parameters.root, -1, modulus) if inverse else parameters.root
    width = 2
    while width <= length:
        step = pow(root, parameters.length // width, modulus)
        half = width // 2
        for start in range(0, length, width):
            weight = 1
            for i in range(start, start + half):
                a = result[i]
                b = result[i + half] * weight % modulus
                result[i] = (a + b) % modulus
                result[i + half] = (a - b) % modulus
                weight = weight * step % modulus
        width *= 2
    if inverse:
        scale = pow(length, -1, modulus)
        result = [v * scale % modulus for v in result]
    return result


def multiply(left, right, parameters=DEFAULT):
    """Linear convolution in the parameter field; the default modulus is 12289."""
    if not left or not right:
        return []
    size = len(left) + len(right) - 1
    length = 1 << (size - 1).bit_length()
    if length > parameters.length:
        raise ValueError(f"the product exceeds this field's radix-2 limit of {parameters.length} coefficients")
    a = transform(list(left) + [0] * (length - len(left)), parameters=parameters)
    b = transform(list(right) + [0] * (length - len(right)), parameters=parameters)
    return transform([x * y % parameters.modulus for x, y in zip(a, b)], inverse=True, parameters=parameters)[:size]


def coefficients(text):
    try:
        return [int(v) for v in text.split(",")]
    except ValueError as exc:
        raise argparse.ArgumentTypeError("enter comma-separated integer coefficients") from exc


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("left", type=coefficients, help="e.g. 1,2,3 for 1+2x+3x²")
    parser.add_argument("right", type=coefficients)
    parser.add_argument("--exponent", type=int, default=12, help="use a prime for length 2^exponent")
    args = parser.parse_args()
    try:
        params = DEFAULT if args.exponent == DEFAULT.exponent else find_parameters(args.exponent)
        if params is None:
            parser.exit(1, f"No suitable 32-bit prime for n={args.exponent}.\n")
        print(multiply(args.left, args.right, params))
    except ValueError as exc:
        parser.error(str(exc))
