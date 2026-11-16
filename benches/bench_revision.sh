#!/usr/bin/env bash

if ! [ "$1" ] ; then
    echo "Usage ./benches/bench_revision.sh [revision]"
    exit 1
fi

source ./benches/bench_utils.sh

repocopy="$(mktemp -p /tmp -d cado-copy.XXXXXXXXX)"
builddir="$(mktemp -p /tmp -d cado-build.XXXXXXXXX)"
repo=$(pwd)

benchcode_rev=$(git log --pretty=oneline -- benches \
            | head -n 1 | cut --delimiter=' ' --fields=1)

: ${resultfile:="$repo/bench_results"}

exceptcmd=""

if [ "$except" ] ; then
    for path in "$except" ; do
        exceptcmd="$exceptcmd -path $builddir/benches/$path -prune -o "
    done
fi

build_instrumented_revision "$1" "$builddir" "$repocopy"

benchfiles="$(find "$builddir/benches" $exceptcmd -name benchlist.csv -print)"
echo $benchfiles
"$repocopy/benches/run_benches.py" --coderev $1 --benchrev "$benchcode_rev" \
    --output "$resultfile" $benchfiles 2>&1 # Get progress reports on stdout

destroy_instrumented_revision "$builddir" "$repocopy"
