#!/usr/bin/env bash

if ! [ "$1" ] ; then
    echo "Usage ./benchs/bench_revision.sh [revision]"
    exit 1
fi

source ./benchs/bench_utils.sh
source ./benchs/guards.sh

guard_hostfile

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

build_instrumented_revision "$1" "$builddir" "$repocopy"

benchfiles="$(find "$builddir/benchs" $exceptcmd -name benchlist.csv -print)"
echo $benchfiles
"$repocopy/benchs/run_benchs.py" --coderev $1 --benchrev "$benchcode_rev" \
    --output "$resultfile" $benchfiles \
    ${ONLY_THESE_BENCHS:+--only $ONLY_THESE_BENCHS} 2>&1
    # Get progress reports on stdout

destroy_instrumented_revision "$builddir" "$repocopy"
