#ifndef BENCHMARK_H
#define BENCHMARK_H

#include <variant>
#include <gmp.h>
#include "utils/gmp_aux.h"

#if defined(__has_include)

#if __has_include("utils/params.hpp")
#include "utils/params.hpp"
#else
#include "utils/params.h"
#endif

#else
#include "utils/params.h" // We're not using C++20, so we must be old
#endif

struct bench_stats {
    // These statistics are kept over the samples, each containing atom runs
    double min;
    double max;
    double mean;
    double variance;

    unsigned int nruns;
    unsigned int atom;
};

struct bench_result {
    bench_result(double sample, unsigned int iters_per_sample=1)
        : samples(1, sample), atom(iters_per_sample) {}

    void accumulate(double sample);
    bench_stats get_stats(double outlier_threshold = .95);


    std::vector<double> samples;
    unsigned int atom;
};

std::ostream& operator<<(std::ostream& o, bench_stats b);

class benchmark {
public:
    benchmark(cxx_param_list& pl);

    bench_result bench();
    static void configure(cxx_param_list& pl); 

    virtual std::string get_name() = 0;

protected:
    virtual double do_batch() = 0;
    virtual void prepare_batch(unsigned int iters)  = 0;

    cxx_gmp_randstate& get_randstate();
private:
    const std::variant<double, unsigned int> work_amount;
    cxx_gmp_randstate r;
    decltype(work_amount) parse_work_amount(cxx_param_list& pl);
    cxx_gmp_randstate parse_random_seed(cxx_param_list& pl);
    double do_one_run();

    unsigned int iters;
};

#endif
