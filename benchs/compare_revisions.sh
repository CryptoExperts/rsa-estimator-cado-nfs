#!/usr/bin/env bash

# Compare current HEAD with master
repocopy_head="$(mktemp -p /tmp -d cado-copy.XXXXXXXXX)"
repocopy_master="$(mktemp -p /tmp -d cado-copy.XXXXXXXXX)"
builddir_head="$(mktemp -p /tmp -d cado-build.XXXXXXXXX)"
builddir_master="$(mktemp -p /tmp -d cado-build.XXXXXXXXX)"
repo="$(pwd)"

originrev=$(git rev-parse HEAD)
masterrev=$(git rev-parse master)

benchcode_rev=$(git log --pretty=oneline benchs \
            | head -n 1 | cut --delimiter=' ' --fields=1)

results="$(mktemp -p /tmp cado-measure.XXXXXXXXX)"

git worktree add -d "$repocopy_head"
git worktree add -d "$repocopy_master"

# Build revision $1, with instrumentation, at $2. Uses source directory at $3.
build_instrumented_revision() {
    git -C "$3" checkout $1 --quiet --force
    cp "$repo/benchs" -r "$3"
    if ! (grep "add_subdirectory[[:blank:]]*(benchs" "$3/CMakeLists.txt"); then
        echo "Revision " $1 " does not support benchmarks, patching in..."
        echo "add_subdirectory(benchs EXCLUDE_FROM_ALL)">>"$3/CMakeLists.txt"
    fi

    cmake -S "$3" -B "$2"
    cmake --build "$2" -j 48
    cmake --build "$2" --target benchmarks -- -k
}

# Collect measurements from rev $1 in results, builddir $2 and with selector $3
collect_measurements() {
"$repo/benchs/run_benchs.py" --coderev $1 \
    --benchrev $benchcode_rev $(find "$2"/benchs -name benchlist.csv) \
    --output "$results" ${3+--only $3};
}

export CFLAGS="-O2"
export CXXFLAGS="-O2"
export PTHREADS=1

build_instrumented_revision $originrev "$builddir_head" "$repocopy_head"
build_instrumented_revision $masterrev "$builddir_master" "$repocopy_master"

collect_measurements $originrev "$builddir_head"
collect_measurements $masterrev "$builddir_master"

outlying_tests="$("$repo"/benchs/analyze_results.py $originrev $masterrev "$results")"

retries=0
while [ -n "$outlying_tests" ] && [ $retries -lt 10 ]; do
    echo "Redoing outlying results" $outlying_tests
    collect_measurements $originrev "$builddir_head"   "$outlying_tests"
    collect_measurements $masterrev "$builddir_master" "$outlying_tests"
    outlying_tests="$("$repo"/benchs/analyze_results.py $originrev $masterrev "$results")"
    retries=$(( $retries + 1 ))
done

echo "Benchmarks done. Result:"

"$repo"/benchs/analyze_results.py $originrev $masterrev "$results" --summarize
ret=$?
git worktree remove --force "$repocopy_head"
git worktree remove --force "$repocopy_master"

if [ $ret -gt 0 ]; then
echo "Regressions are likely!"
else
echo "No regression detected"
fi

exit $ret
