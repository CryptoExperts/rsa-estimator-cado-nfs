#ifndef CADO_BENCH_ARITHXX
#define CADO_BENCH_ARITHXX


#include "benchmark.hpp"
#include "arithxx/mod_mpz_new.hpp"
#include "arithxx/modredc126.hpp"
#include "arithxx/modredc64.hpp"
#include "arithxx/modredc96.hpp"
#include "gmpxx.h"

struct bench_arithxx_params {
    static void configure(cxx_param_list& pl) {
        decltype(bench)::configure(pl);
        decltype(iter)::configure(pl);
        decltype(bits)::configure(pl);
    }

    parameter_with_default<std::string,
        "bench",
        "which bench to run (mul, sqr, add+sub, dadd, div3, pow, 2pow, inv, gcd, isprime)",
        "mul"> bench;
    parameter_with_default<size_t,
        "iter",
        "number of iterations per batch",
        "1000"> iter;
    parameter_with_default<unsigned int,
        "bits",
        "modulus size in bits",
        "50"> bits;

    bench_arithxx_params(cxx_param_list& pl)
    : bench(pl),
      iter(pl),
      bits(pl) {}
};

template<typename layer>
struct bench_arithxx : public benchmark {

    using Modulus = typename layer::Modulus;
    using Residue = typename layer::Residue;
    using Integer = typename layer::Integer; 

    bench_arithxx(cxx_param_list& pl)
    : benchmark(pl), pms(pl), w(make_scratch()) {}

    void prepare_batch() override;
    std::string get_name() override;
    double do_batch() override;

    bench_arithxx_params pms;

    struct scratch {
        scratch(unsigned int nbits, unsigned int iters,
                cxx_gmp_randstate& random);
        scratch(scratch&&) = default;
        scratch& operator=(scratch&&) = default;

        Modulus m;
        Residue x,y,z,
                px, pz, qx, qz, dx, dz,
                u, v, t;

        Integer g;

        std::vector<uint64_t> exponents;
    } w;
private:
    scratch make_scratch();
};

// Do dispatch in get_bench !!

#endif
