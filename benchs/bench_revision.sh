#!/usr/bin/env bash

if ! [ "$1" ] ; then
    echo "Usage ./benchs/bench_revision.sh [revision]"
    exit 1
fi

repocopy="$(mktemp -p /tmp -d cado-copy.XXXXXXXXX)"
builddir="$(mktemp -p /tmp -d cado-build.XXXXXXXXX)"
repo=$(pwd)

benchcode_rev=$(git log --pretty=oneline benchs \
            | head -n 1 | cut --delimiter=' ' --fields=1)

: ${resultfile:="$repo/bench_results"}

exceptcmd=""

if [ "$except" ] ; then
    for path in "$except" ; do
        exceptcmd="$exceptcmd -path $builddir/benchs/$path -prune -o "
    done
fi

git worktree add -d "$repocopy"
git -C "$repocopy" checkout $1 --quiet --force
cp "$repo/benchs" -r "$repocopy"

if ! (grep "add_subdirectory[[:blank:]]*(benchs" "$repocopy/CMakeLists.txt"); then
    echo "Revision " $1 " does not support benchmarks, patching in..."
    echo "add_subdirectory(benchs EXCLUDE_FROM_ALL)">>"$repocopy/CMakeLists.txt"
fi

# Consider setting CMAKE_BUILD_PARALLEL_LEVEL to an appropriate value
export CFLAGS="-O2"
export CXXFLAGS="-O2"
export PTHREADS=1

cmake -S "$repocopy" -B "$builddir"
cmake --build "$builddir"
cmake --build "$builddir" --target benchmarks -- -k

benchfiles="$(find "$builddir/benchs" $exceptcmd -name benchlist.csv -print)"
echo $benchfiles
"$repocopy/benchs/run_benchs.py" --coderev $1 --benchrev "$benchcode_rev" \
    --output "$resultfile" $benchfiles 2>&1 # Get progress reports on stdout

git worktree remove --force "$repocopy"
rm -rf "$builddir"
