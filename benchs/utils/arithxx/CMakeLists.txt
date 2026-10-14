include_directories(${PROJECT_SOURCE_DIR}/utils/arithxx)

add_bench_executable(arithxx arithxx.cpp)
target_link_libraries(arithxx PUBLIC bench_harness utils)

add_custom_command(TARGET arithxx POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
    ${CMAKE_CURRENT_SOURCE_DIR}/benchlist.csv
    $<TARGET_FILE_DIR:arithxx>)
