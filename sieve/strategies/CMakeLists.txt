include_directories (utils_st)
include_directories (../ecm)
include_directories (${CMAKE_CURRENT_BINARY_DIR})

set (SUF_UTILS utils_st/)
set (SRC_UTILS
    ${SUF_UTILS}convex_hull.cpp ${SUF_UTILS}fm.cpp ${SUF_UTILS}tab_fm.cpp
    ${SUF_UTILS}strategy.cpp ${SUF_UTILS}tab_strategy.cpp)

set (SRC_PATTERNS
    factorization_patterns.cpp ${SUF_UTILS}factorization_pattern.cpp)

set (LIB_EXEC facul utils)

add_executable(gfm gfm_exec.cpp generate_factoring_method.cpp ${SRC_UTILS})
target_link_libraries(gfm PRIVATE ${LIB_EXEC})

add_executable(benchfm benchfm_exec.cpp generate_factoring_method.cpp ${SRC_UTILS})
target_link_libraries(benchfm PRIVATE ${LIB_EXEC})

add_executable(gst 
  gst_exec.cpp
  generate_strategies.cpp
  ${SRC_PATTERNS}
  ${SRC_UTILS})

target_link_libraries(gst PRIVATE ${LIB_EXEC})

add_executable(finalst 
  final_exec.cpp
  finding_good_strategy.cpp
  ${SRC_UTILS})

target_link_libraries(finalst PRIVATE ${LIB_EXEC})

add_executable(list_factorization_patterns
  list_factorization_patterns.cpp
  ${SRC_PATTERNS})

target_link_libraries(list_factorization_patterns PRIVATE utils)


include(CMakeLists-nodist.txt OPTIONAL)
