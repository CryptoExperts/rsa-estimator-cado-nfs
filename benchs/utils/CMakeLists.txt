include_directories(${PROJECT_SOURCE_DIR}/utils)

add_bench_executable(double_poly_roots double_poly_roots.cpp)
target_link_libraries(double_poly_roots PUBLIC bench_harness utils)

add_subdirectory(arith)
add_subdirectory(arithxx)

add_custom_command(TARGET double_poly_roots POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
    ${CMAKE_CURRENT_SOURCE_DIR}/benchlist.csv
    $<TARGET_FILE_DIR:double_poly_roots>)
