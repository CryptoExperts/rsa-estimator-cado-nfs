#include "cado.h" // IWYU pragma: keep

#include <cstdio>
#include <cstdlib>

#include <map>
#include <sstream>
#include <string>
#include <exception>
#include <vector>

#include "fmt/base.h"
#include "fmt/format.h"

#include "ecm/facul_ecm.h"
#include "ecm/facul_method.hpp"
#include "ecm/facul_strategies.hpp"
#include "macros.h"
#include "utils_cxx.hpp"

/* The strategy file is written by choose_cofactoring_strategies, in sieve/strategies, and read
 * back here. Until now only the reading half was tested. This writes one
 * method of every family the parser knows about, reads the result back,
 * and checks that nothing changed on the way.
 */

static std::vector<facul_method::parameters_with_side> every_family()
{
    std::vector<facul_method::parameters_with_side> v;
    v.emplace_back(0, PM1_METHOD, 315UL, 2205UL);
    v.emplace_back(1, PP1_27_METHOD, 525UL, 3255UL);
    v.emplace_back(0, PP1_65_METHOD, 975UL, 107250UL);
    for (auto const para: {BRENT12, MONTY12, MONTY16, MONTYTWED12})
        v.emplace_back(1, EC_METHOD, 105UL, 3255UL, para, 2UL, 1);
    return v;
}

int main()
{
    int rc = EXIT_SUCCESS;
    auto fail = [&rc](std::string const & what) {
        fmt::print(stderr, "error: {}\n", what);
        rc = EXIT_FAILURE;
    };

    /* What choose_cofactoring_strategies produces is a strategy_file:
     * a chain of methods for each pair of cofactor sizes. Build one,
     * write it the way that binary does, and read it back through the
     * parser las uses. */
    facul_strategies::strategy_file wanted;
    wanted[{30, 30}] = every_family();
    wanted[{28, 31}] = {
        facul_method::parameters_with_side(0, PM1_METHOD, 315UL, 2205UL),
        facul_method::parameters_with_side(1, EC_METHOD, 105UL, 3255UL,
                                           MONTYTWED12, 2UL, 1),
    };

    /* every family must have a name, and they must all differ */
    auto const & families = wanted[{30, 30}];
    for (size_t i = 0; i < families.size(); i++)
        for (size_t j = i + 1; j < families.size(); j++)
            if (facul_method_name(families[i]) == facul_method_name(families[j]))
                fail(fmt::format("two families share the name {}",
                                 facul_method_name(families[i])));

    std::ostringstream os;
    for (auto const & [sizes, chain]: wanted)
        write_strategy_file_entry(os, sizes, chain, 0.5, 1.0);
    std::string const text = os.str();

    // coverity[secure_temp]
    FILE * f = tmpfile();
    DIE_ERRNO_DIAG(f == nullptr, "tmpfile(%s)", "");
    fputs(text.c_str(), f);
    fflush(f);

    std::vector<unsigned long> const B(2, 1UL << 20);
    std::vector<unsigned int> const lpb(2, 25);
    std::vector<unsigned int> const mfb(2, 50);

    try {
        auto const F = facul_strategies(B, lpb, mfb, true, f, 0);
        for (auto const & [sizes, chain]: wanted) {
            auto const & got = F(sizes);
            if (got.size() != chain.size()) {
                fail(fmt::format("[{}]: wrote {} methods, read back {}",
                                 join(sizes, ", "), chain.size(), got.size()));
                continue;
            }
            for (size_t i = 0; i < chain.size(); i++) {
                if (got[i].side != chain[i].side)
                    fail(fmt::format("[{}] method {}: side {} became {}",
                                     join(sizes, ", "), i, chain[i].side,
                                     got[i].side));
                if (got[i].method->method != chain[i].method)
                    fail(fmt::format(
                        "[{}] method {}: {} did not survive the round trip",
                        join(sizes, ", "), i, facul_method_name(chain[i])));
            }
        }
    } catch (std::exception const & e) {
        fail(fmt::format("the parser rejected what we wrote: {}\n{}", e.what(),
                         text));
    }

    fclose(f);
    return rc;
}
