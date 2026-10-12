#include "utils/params.hpp"
#include "utils/cado_main.hpp"

#include "benchmark.hpp"
#include <iostream>

/*
    External benchmarks should define this:
*/

extern void configure(cxx_param_list& pl);
extern std::unique_ptr<benchmark> get_bench(cxx_param_list& pl);

int main_(int argc, const char** argv) {
	cxx_param_list pl;

    benchmark::configure(pl);
    configure(pl);

    if(argc) {
        pl.usage_header = argv[0] + pl.usage_header;
    }

    pl.process_command_line(argc, argv);

    auto bptr = get_bench(pl);
    auto results = bptr->bench();

    std::cout << bptr->get_name() << results.get_stats() << std::endl;
	return 0;
}

int main(int argc, const char** argv) {
	return cado::main_wrapper(main_, argc, argv);
}
