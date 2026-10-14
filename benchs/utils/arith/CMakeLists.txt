#include_directories(${PROJECT_SOURCE_DIR}/utils/arith)

add_bench_executable(arith
    arith.cpp
    bench_arith_ul.cpp
    bench_arith_15ul.cpp
    bench_arith_2ul2.cpp
    bench_arith_mpz.cpp)

target_link_libraries(arith PUBLIC bench_harness utils)

add_custom_command(TARGET arith POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
    ${CMAKE_CURRENT_SOURCE_DIR}/benchlist.csv
    $<TARGET_FILE_DIR:arith>)
