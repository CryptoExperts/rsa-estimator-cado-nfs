#include "cado.h"       // IWYU pragma: keep

#include <cstddef>

#include <algorithm>
#include <vector>
#include <string>
#include <stdexcept>

#include <cstdint>
#include <cmath>

#include "fmt/base.h"

#include "mpz_poly.h"
#include "polyselect_norms.hpp"
#include "gmp_aux.h"
#include "timing.h"
#include "utils_cxx.hpp"
#include "params.hpp"

#include "../benchmark.hpp"

struct lognorm_tester : public benchmark {
    parameter_with_default<std::string,
        "bench",
        "which bench to run",
        "l2_lognorm,l2_skewness,l2_combined_skewness2,l2_skew_lognorm"> tests;
    parameter_with_default<size_t,
        "iter",
        "number of iterations per batch",
        "1000"> loops;
    parameter<unsigned long,
        "seed",
        "random_seed"> seed;
    parameter_with_default<int,
        "bits",
        "average coeff bits", "60"> bits;
    parameter<int,
        "skewbits",
        "typical skewness bits"> skewbits;
    parameter_with_default<int,
        "deg",
        "degree", "6"> deg;

    static void configure(cxx_param_list & pl)
    {
        decltype(tests)::configure(pl);
        decltype(loops)::configure(pl);
        decltype(seed)::configure(pl);
        decltype(bits)::configure(pl);
        decltype(skewbits)::configure(pl);
        decltype(deg)::configure(pl);
    }

    explicit lognorm_tester(cxx_param_list & pl)
        : benchmark(pl)
        , tests(pl)
        , loops(pl)
        , seed(pl)
        , bits(pl)
        , skewbits(pl)
        , deg(pl)
        , fgs(loops())
    {
        if (skewbits())
            pl.fail("skewbits != 0 is not yet implemented");

        /* Given the forwarding of r to benchmark(), this first batch will
           likely be identical to the next one. This however ensures that
           the object is in a valid state given the command line parameters.
        */
        prepare_batch();
    }

    std::vector<std::pair<cxx_mpz_poly, cxx_mpz_poly>> fgs;

    void prepare_batch() override {
        constexpr auto flags = MPZ_POLY_SIGNED_COEFFICIENTS;
        auto& randstate = get_randstate();

        for(auto& ppair : fgs) {
            mpz_poly_set_randomb(ppair.first, deg(), randstate, bits(), flags);
            mpz_poly_set_randomb(ppair.second, 1, randstate, 60, flags);
        }

    }

    std::string get_name() override {
        return tests();
    }

    template<typename T>
    double do_test(T t) {
        double s = 0;
        for(const auto& p : fgs) {
            s += t(p);
        }

        return s;
    }


    double do_batch() override {
        auto const& s = tests();
        if (s == "l2_lognorm") {
            return do_test(
                [&](const std::pair<cxx_mpz_poly, cxx_mpz_poly>& pair) {
                return L2_lognorm(pair.first, 1.2345);
                });
        } else if (s == "l2_skew_lognorm") {
            return do_test(
                [&](const std::pair<cxx_mpz_poly, cxx_mpz_poly>& pair) {
                return L2_skew_lognorm(pair.first);
                });
        } else if (s == "l2_skewness") {
            return do_test(
                [&](const std::pair<cxx_mpz_poly, cxx_mpz_poly>& pair) {
                return L2_skewness(pair.first);
                });
        } else if (s == "l2_combined_skewness2") {
            return do_test(
                [&](const std::pair<cxx_mpz_poly, cxx_mpz_poly>& pair) {
                return L2_combined_skewness2(pair.first, pair.second);
                });
        } else {
            throw std::invalid_argument(s);
        }
    }
};

void configure(cxx_param_list& pl) {
    return lognorm_tester::configure(pl);
}

std::unique_ptr<benchmark> get_bench(cxx_param_list& pl) {
    return std::make_unique<lognorm_tester>(pl);
}
