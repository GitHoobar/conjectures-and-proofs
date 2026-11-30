// Compile with C++17 and GMP. Test every residue n modulo each supplied period.
// Rotating the three exponents by -n preserves coprimality and interchanges
// n and -n. It suffices to process 0 <= n <= L/2.
#include <gmpxx.h>
#include <algorithm>
#include <cstdlib>
#include <iostream>
#include <numeric>
#include <vector>

int main(int argc, char** argv) {
    if (argc < 2) return 2;
    for (int arg = 1; arg < argc; ++arg) {
        const int period = std::stoi(argv[arg]);
        if (period < 2 || period > 2000000) return 2;
        const mpz_class modulus = (mpz_class(1) << period) - 1;
        unsigned long tests = 0;
        int covers = 0, hardest = 0, longest = 0;
        for (int n = 0; n <= period / 2; ++n) {
            const mpz_class constant = (mpz_class(1) << n) + 1;
            const int common = std::gcd(n, period);
            const int stride = common & -common;
            int tried = 0;
            auto escapes = [&](int k) {
                mpz_class term = constant, divisor;
                // Addition is necessary if k = n or k = 0.
                mpz_class monomial(1);
                mpz_mul_2exp(monomial.get_mpz_t(), monomial.get_mpz_t(), k);
                term += monomial;
                mpz_gcd(divisor.get_mpz_t(), term.get_mpz_t(), modulus.get_mpz_t());
                ++tests; ++tried;
                return divisor == 1;
            };
            bool found = false;
            // If ord_p(2) = 2^j divides n and k-1 has valuation j-1,
            // a prime factor of 2^(2^(j-1))+1 divides the trinomial.
            // Probe the other k first. The fallback also works for odd periods.
            for (int k = 1 % stride; k < period && !found; k += stride)
                found = escapes(k);
            for (int k = 0; k < period && !found; ++k)
                if (k % stride != 1 % stride) found = escapes(k);
            if (!found) {
                ++covers;
                std::cout << "candidate period " << period << ", n = " << n << std::endl;
            }
            if (tried > longest) { longest = tried; hardest = n; }
        }
        std::cout << "period " << period << ", full covers " << covers
                  << ", gcd tests " << tests << ", largest probe count " << longest
                  << " at n = " << hardest << std::endl;
    }
}
