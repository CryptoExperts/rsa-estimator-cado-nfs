export CFLAGS="-O2 -DNDEBUG"
export CXXFLAGS="-O2 -DNDEBUG"
export PTHREADS=1

repo=$(pwd)

# Consider setting CMAKE_BUILD_PARALLEL_LEVEL to an appropriate value
# Build revision $1, with instrumentation, at $2. Uses source directory at $3.
build_instrumented_revision() {
    local MPI=1 # Force a build with MPI support, for reproductibility.
    # This is a local variable because we want the calling script to be able
    # to set MPI to the MPI binaries' directory if need be.

    git worktree add -d "$3"

    git -C "$3" checkout $1 --quiet --force
    cp "$repo/benches" -r "$3"
    if ! (grep "add_subdirectory[[:blank:]]*(benches" "$3/CMakeLists.txt"); then
        echo "Revision " $1 " does not support benchmarks, patching in..."
        echo "add_subdirectory(benches EXCLUDE_FROM_ALL)">>"$3/CMakeLists.txt"
    fi


    if type -p nix > /dev/null 2>&1 && [ -f shell.nix ] ; then
        echo "Trying to make a reproducible build..."
        # This is useless for regular builds, but nix builds do need them
        arch="$(gcc -march=native -Q --help=target | grep "march" | head -n 1 \
                | cut --delimiter='=' --fields=2 | tr -d '[:space:]')"
        echo "Detected architecture" $arch
        CFLAGS="$CFLAGS -march=$arch -mtune=$arch"
        CXXFLAGS="$CXXFLAGS -march=$arch -mtune=$arch"

        nix-build shell.nix --argstr CFLAGS "$CFLAGS" \
                            --argstr CXXFLAGS "$CXXFLAGS" \
                            ${MPI:+ --arg MPI true} \
                            --arg doBench true
        if [ $? -eq 0 ] ; then
            echo "Reproducible build succeeded!"
            rm -rf "$2"
            ln -s $(realpath result/lib/cado-nfs-*) "$2"
            echo "$2" "is now a symlink to inside a nix-build."
            return 0
        fi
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

# Build the trailing part of a find commandline in findcmd, understands
# `EXCEPT_THESE_BENCH_PATHS` to prune subpaths.
build_find_cmdline() {
    local exceptcmd=""
    if [ "$EXCEPT_THESE_BENCH_PATHS" ] ; then
        for path in "$EXCEPT_THESE_BENCH_PATHS" ; do
            exceptcmd="$exceptcmd -path $builddir/benches/$path -prune -o "
        done
    fi
    findcmd="$exceptcmd -name benchlist.csv -print"
}
