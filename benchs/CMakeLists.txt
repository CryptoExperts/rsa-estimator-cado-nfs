add_custom_target(benchmarks)

add_library(bench_harness
    harness.cpp
    benchmark.cpp
    bench_params.cpp)
target_link_libraries(bench_harness)

function(add_bench_executable)
    add_executable(${ARGV})
    add_dependencies(benchmarks ${ARGV0})
endfunction()

include_directories(.)

add_subdirectory(polyselect)
add_subdirectory(utils)
add_subdirectory(rsa240)


configure_file(benchlist.csv benchlist.csv ESCAPE_QUOTES @ONLY)
