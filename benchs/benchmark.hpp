#ifndef BENCHMARK_H
#define BENCHMARK_H

#include <variant>
#include <gmp.h>
#include "utils/params.hpp"
#include "utils/gmp_aux.h"

struct bench_result {
    bench_result(double sample, unsigned int iters_per_sample=1)
        : min(sample), max(sample), mean(sample), variance(0),
          nruns(1), atom(iters_per_sample) {}

    void accumulate(double sample) {
        min = std::min(min, sample);
        max = std::max(max, sample);

        double power = variance + mean*mean;
        mean = (mean * nruns + sample)/(nruns + 1.0);
        variance = (power*nruns + sample*sample)/(nruns + 1.0) - mean*mean;

        nruns += 1;
    }

    // These statistics are kept over the samples, each containing atom runs
    double min;
    double max;
    double mean;
    double variance;

    unsigned int nruns;
    unsigned int atom;
};

std::ostream& operator<<(std::ostream& o, bench_result b);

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
