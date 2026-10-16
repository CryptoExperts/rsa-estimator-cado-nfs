#!/usr/bin/env bash

# Compare current HEAD with master
repocopy="$(mktemp -p /tmp -d cado-copy.XXXXXXXXX)"
builddir_head="$(mktemp -p /tmp -d cado-build.XXXXXXXXX)"
builddir_master="$(mktemp -p /tmp -d cado-build.XXXXXXXXX)"
repo="$(pwd)"

originrev=$(git rev-parse HEAD)
masterrev=$(git rev-parse master)

results="$(mktemp -p /tmp cado-measure.XXXXXXXXX)"

git worktree add -d "$repocopy"

# Build revision $1, with instrumentation, at $2.
build_instrumented_revision() {
    git -C "$repocopy" checkout $1 --quiet --force
    cp "$repo/benchs" -r "$repocopy"
    if ! (grep "add_subdirectory[[:blank:]]*(benchs" "$repocopy/CMakeLists.txt"); then
        echo "Revision " $1 " does not support benchmarks, patching in..."
        echo "add_subdirectory(benchs EXCLUDE_FROM_ALL)">>"$repocopy/CMakeLists.txt"
    fi

    cmake -S "$repocopy" -B "$2"
    cmake --build "$2" -j 48
    cmake --build "$2" --target benchmarks -- -k
}

# Collect measurements from rev $1 in results, builddir $2 and with selector $3
collect_measurements() {
    if [ $# -gt 2 ]; then
        testselector="--only $3";
    else
        testselector=""
    fi

"$repo/benchs/run_benchs.py" --currentrev $1 \
    --originrev $originrev $(find "$2"/benchs -name benchlist.csv) \
    --output "$results" $testselector;
}

build_instrumented_revision $originrev $builddir_head
build_instrumented_revision $masterrev $builddir_master

collect_measurements $originrev $builddir_head
collect_measurements $masterrev $builddir_master

outlying_tests="$("$repo"/benchs/analyze_results.py $originrev $masterrev $results)"

retries=0
while [ -n "$outlying_tests" ] && [ $retries -lt 10 ]; do
    echo "Redoing outlying results" $outlying_tests
    collect_measurements $originrev $builddir_head   "$outlying_tests"
    collect_measurements $masterrev $builddir_master "$outlying_tests"
    outlying_tests="$("$repo"/benchs/analyze_results.py $originrev $masterrev $results)"
    retries=$(( $retries + 1 ))
done

"$repo"/benchs/analyze_results.py $originrev $masterrev $results --summarize
ret=$?
git worktree remove --force "$repocopy"

if [ $ret -gt 0 ]; then
echo "Regressions are likely!"
else
echo "No regression detected"
fi

exit $ret
