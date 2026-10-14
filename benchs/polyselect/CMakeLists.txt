include_directories(${PROJECT_SOURCE_DIR}/polyselect)


add_bench_executable(lognorm lognorm.cpp)
target_link_libraries(lognorm PUBLIC bench_harness utils polyselect_common)

add_custom_command(TARGET lognorm POST_BUILD
    COMMAND ${CMAKE_COMMAND} -E copy_if_different
    ${CMAKE_CURRENT_SOURCE_DIR}/benchlist.csv
    $<TARGET_FILE_DIR:lognorm>)
