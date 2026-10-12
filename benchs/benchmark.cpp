#include "benchmark.hpp"

benchmark::benchmark(cxx_param_list& pl)
    : work_amount(parse_work_amount(pl)), r() {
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

void benchmark::configure(cxx_param_list& pl) {
    // FIXME this gets sort of ugly...
	pl.usage_header =
		"<name> {walltime <T> | reps <N>} <bench parameters...>";

	pl.declare_usage("reps",
		"fixed number of repetitions for the test.");
    pl.configure_alias("reps", "-r");

	pl.declare_usage("walltime",
		"walltime target (in seconds).");
    pl.configure_alias("walltime", "-w");
}

double benchmark::do_one_run() {
    prepare_batch();

    const auto begin = std::chrono::steady_clock::now();
    do_batch();
    std::chrono::duration<double> duration
        = std::chrono::steady_clock::now() - begin;

    return duration.count();  
}

bench_result benchmark::bench() {
    bench_result res(do_one_run());

    if(std::holds_alternative<double>(work_amount)) {
        double walltime = std::get<double>(work_amount);
        while(res.nruns * res.mean < walltime) {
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
    return o << '\t' << b.mean
             << "\t(+-" << std::sqrt(b.variance)
             << "\tmin=" << b.min
             << "\tmax=" << b.max << ")";
}
