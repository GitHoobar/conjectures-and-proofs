// Necessary prime factors for a periodic cover of 1 + 2^n + 2^k.
// Usage: trace_filter M. The default period is 2^23. Storage grows with M.
//
// Let x = 2^n. Testing k congruent to 2n+1 and 1-n modulo M requires
// distinct odd covering primes dividing P(x)=2x^2+x+1 and Q(x)=x^2+x+2.
// A common odd prime would give x^2=1 by subtraction, but neither 1 nor
// -1 is a common root. The discriminant is -7. Quadratic reciprocity puts
// these primes in the classes 1, 2, 4 modulo 7. The exceptional prime 7
// cannot occur: the two roots are 5 and 3, outside the powers of 2 mod 7.
//
// If P(x)=0 put u=2x; if Q(x)=0 put u=x. In either case v=-1-u satisfies
// uv=2. Since u is a power of 2 and 2^M=1 modulo the covering prime,
// u^M=v^M=1. Hence that prime divides gcd(2^M-1, T_M-2), where T_j is
// the integral power sum of the roots of Y^2+Y+2. OddCover.lean gives the
// additional, distinct P(2^((n-1)/2)) prime required when n is odd.

#include <gmpxx.h>
#include <charconv>
#include <cstdint>
#include <iostream>
#include <limits>
#include <string_view>
#include <utility>
#include <vector>

static mpz_class two_to(unsigned long exponent) {
    mpz_class power = 1;
    mpz_mul_2exp(power.get_mpz_t(), power.get_mpz_t(), exponent);
    return power;
}

// T_2h = T_h^2 - 2*2^h and T_(2h+1) = T_h*T_(h+1) + 2^h.
static std::pair<mpz_class, mpz_class> traces(unsigned long n) {
    if (n == 0) return {2, -1};
    const auto half = n / 2;
    const auto [a, b] = traces(half);
    const mpz_class power = two_to(half);
    const mpz_class middle = a * b + power;
    if (n % 2 == 0) return {a * a - 2 * power, middle};
    return {middle, b * b - 4 * power};
}

static std::vector<std::uint32_t> distinct_factors(std::uint32_t value) {
    std::vector<std::uint32_t> factors;
    for (std::uint32_t p = 2; p <= value / p; ++p) {
        if (value % p != 0) continue;
        factors.push_back(p);
        while (value % p == 0) value /= p;
    }
    if (value > 1) factors.push_back(value);
    return factors;
}

int main(int argc, char** argv) {
    unsigned long period = 1UL << 23;
    if (argc == 2) {
        const std::string_view input(argv[1]);
        const auto result = std::from_chars(input.data(), input.data() + input.size(), period);
        if (result.ec != std::errc{} || result.ptr != input.data() + input.size() || period == 0) {
            std::cerr << "Expected a positive integer period.\n";
            return 2;
        }
    } else if (argc > 2) {
        std::cerr << "Usage: trace_filter [period]\n";
        return 2;
    }
    const mpz_class modulus = two_to(period) - 1;
    const mpz_class trace_difference = traces(period).first - 2;
    const mpz_class common = gcd(modulus, trace_difference);
    std::cout << "Period " << period << "\nTrace gcd " << common << '\n';
    if (common > std::numeric_limits<std::uint32_t>::max()) {
        std::cout << "Factor the displayed gcd to apply the splitting-prime test.\n";
        return 0;
    }
    const auto factors = distinct_factors(static_cast<std::uint32_t>(common.get_ui()));
    unsigned split = 0;
    std::cout << "Distinct prime factors:";
    for (auto prime : factors) {
        std::cout << ' ' << prime;
        const auto residue = prime % 7;
        if (residue == 1 || residue == 2 || residue == 4) ++split;
    }
    std::cout << "\nPrimes in classes 1, 2, 4 mod 7: " << split << '\n';
    if (split < 2) std::cout << "No modular cover for any lower exponent.\n";
    else if (split == 2) std::cout << "No modular cover for an odd lower exponent.\n";
    else std::cout << "The necessary prime-count condition holds.\n";
}
