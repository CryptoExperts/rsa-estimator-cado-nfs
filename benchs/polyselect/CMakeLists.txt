include_directories(${PROJECT_SOURCE_DIR}/polyselect)


add_executable(lognorm lognorm.cpp)
target_link_libraries(lognorm PUBLIC bench_harness utils polyselect_common)
