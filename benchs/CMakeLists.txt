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


add_custom_command(TARGET benchmarks POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
    ${CMAKE_CURRENT_SOURCE_DIR}/benchlist.csv
    $<TARGET_FILE_DIR:bench_harness>)
