#include "benchmark.hpp"

benchmark::benchmark(cxx_param_list& pl)
    : work_amount(parse_work_amount(pl)),
      r(parse_random_seed(pl)) {

    if(!pl.parse("iters", iters)) {
        iters = 1000;
    }
}

decltype(benchmark::work_amount)
benchmark::parse_work_amount(cxx_param_list& pl) {
    double walltime; unsigned int nreps;

    if(!pl.parse("walltime", walltime) || !(walltime > 0.0) ) {
        if(!pl.parse("reps", nreps) || nreps == 0) {
            pl.fail("Benchmarks need either a target walltime or"
                    " a number of repetitions");
        } else {
            return nreps;
        }
    } else {
        return walltime;
    }
}

cxx_gmp_randstate
benchmark::parse_random_seed(cxx_param_list& pl) {
    cxx_gmp_randstate st;

    unsigned long int seed;
    if(pl.parse("seed", seed)) {
        gmp_randseed_ui(st, seed);
    }

    return st;
}

void benchmark::configure(cxx_param_list& pl) {
	pl.usage_header =
		"[walltime=<T> | reps=<N>] [seed=<s>] <bench parameters...>";

	pl.declare_usage("reps",
		"fixed number of repetitions for the test.");
    pl.configure_alias("reps", "-r");

	pl.declare_usage("walltime",
		"walltime target (in seconds).");
    pl.configure_alias("walltime", "-w");

    pl.declare_usage("seed",
        "random seed");

    pl.declare_usage("iters",
        "number of iterations per batch (default 1000)");

}

double benchmark::do_one_run() {
    prepare_batch(iters);

    const auto begin = std::chrono::steady_clock::now();
    do_batch();
    std::chrono::duration<double> duration
        = std::chrono::steady_clock::now() - begin;

    return duration.count();  
}

bench_result benchmark::bench() {
    const auto begin = std::chrono::steady_clock::now();
    bench_result res(do_one_run(), iters);

    if(std::holds_alternative<double>(work_amount)) {
        double walltime = std::get<double>(work_amount);
        auto elapsed_time = [&]() {
            return std::chrono::duration<double>
                (std::chrono::steady_clock::now() - begin).count();
        };

        while(elapsed_time() < walltime) {
            res.accumulate(do_one_run());
        }
    } else {
        unsigned int nreps = std::get<unsigned int>(work_amount);
        while(res.nruns < nreps) {
            res.accumulate(do_one_run());
        }
    }

    return res;
}

cxx_gmp_randstate& benchmark::get_randstate() {
    return r;
}

std::ostream& operator<<(std::ostream& o, bench_result b) {
    return o << '\t' << b.mean/b.atom <<  "\t(" << b.mean
             << "\t+-" << std::sqrt(b.variance)
             << "\tmin=" << b.min
             << "\tmax=" << b.max
             << "\truns=" << b.nruns << "x" << b.atom << ")\n";
}
