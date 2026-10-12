
add_library(bench_harness
    harness.cpp
    benchmark.cpp)
target_link_libraries(bench_harness PRIVATE utils)

include_directories(.)

add_subdirectory(polyselect)
add_subdirectory(utils)
