export CFLAGS="-O2 -DNDEBUG"
export CXXFLAGS="-O2 -DNDEBUG"
export PTHREADS=1
export MPI=1

repo=$(pwd)

# Consider setting CMAKE_BUILD_PARALLEL_LEVEL to an appropriate value
# Build revision $1, with instrumentation, at $2. Uses source directory at $3.
build_instrumented_revision() {
    git worktree add -d "$3"

    git -C "$3" checkout $1 --quiet --force
    cp "$repo/benchs" -r "$3"
    if ! (grep "add_subdirectory[[:blank:]]*(benchs" "$3/CMakeLists.txt"); then
        echo "Revision " $1 " does not support benchmarks, patching in..."
        echo "add_subdirectory(benchs EXCLUDE_FROM_ALL)">>"$3/CMakeLists.txt"
    fi

    cmake -S "$3" -B "$2"
    cmake --build "$2"
    cmake --build "$2" --target benchmarks -- -k
}

# Cleanup build directory at $1 and git worktree at $2
destroy_instrumented_revision() {
    rm -rf "$1"
    git worktree remove --force "$2"
}
