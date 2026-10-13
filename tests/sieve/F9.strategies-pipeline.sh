#!/usr/bin/env bash

# The pipeline that builds strategy files from what the default chain
# does on real cofactors:
#   las -dump-cofactors -> cofactoring_trajectories
#       -> strategies_from_trajectories -> strategy file
# Which pairs a strategy built from prefixes of the default chain finds
# does not depend on timings: the trajectories say it exactly, and
# strategies_from_trajectories -predict writes it. replay_cofactoring,
# which runs facul_all() as las does, must find exactly those pairs with
# the strategy file. The strategies themselves depend on the timings, so
# they are not pinned.

FB="$1"

set -e

if [ "$CADO_DEBUG" ] ; then set -x ; fi

BINDIR="${CADO_NFS_BINARY_DIR?missing}/sieve"
SRCDIR="${CADO_NFS_SOURCE_DIR?missing}"
cd "${wdir:?missing}"

# three large primes on each side, so that some chains split a
# composite and have to finish it
params=(-lim0 2300000 -lim1 1200000 -lpb0 26 -lpb1 26 -mfb0 78 -mfb1 78)

# Every cell, with one cheap method per side: las spends next to nothing
# on the cofactorization, and its survivor filter keeps everything.
for r0 in $(seq 0 78) ; do
    for r1 in $(seq 0 78) ; do
        echo "[r0=$r0, r1=$r1] [S0: PM1, 30, 100] [S1: PM1, 30, 100]"
    done
done > all.st

"$BINDIR/las" -poly "$SRCDIR/parameters/polynomials/F9.poly" -fb1 "$FB" \
    "${params[@]}" -lambda0 3.1 -lambda1 3.1 -I 12 -file-cofact all.st \
    -q0 1200000 -q1 1200030 -t 2 -dump-cofactors all.dump -out las.out

# One special-q gives some 35000 pairs, most of them of 61 to 78 bits,
# which a 32-bit build factors on the slow generic arithmetic: one in
# eight is plenty here. las writes them in thread order: sort first.
LC_ALL=C sort all.dump | awk 'NR % 8 == 1' > pairs.dump

"$BINDIR/strategies/cofactoring_trajectories" -in pairs.dump \
    -out traj.txt -times times.txt "${params[@]}" -ncurves 10 -t 2

"$BINDIR/strategies/strategies_from_trajectories" -traj traj.txt \
    -times times.txt -C0 2 -out gen.st -cells gen.cells -predict predicted

"$BINDIR/strategies/replay_cofactoring" -in pairs.dump "${params[@]}" \
    -file-cofact gen.st -smooth found -t 2 > replay.out
cat replay.out

fail() { echo "$*" >&2 ; exit 1 ; }

# -smooth counts the lines of the dump, -predict those of the
# trajectories, which skip the pairs above mfb: there must be none
grep -q "skipped 0 above mfb" replay.out || fail "pairs above mfb in the dump"

ncells=$(cut -d' ' -f1,2 traj.txt | sort -u | wc -l)
naccepted=$(wc -l < gen.cells)
npredicted=$(wc -l < predicted)
echo "$ncells cells, $naccepted accepted, $npredicted pairs predicted smooth"
[ "$npredicted" -gt 0 ] || fail "no pair predicted smooth"
[ "$naccepted" -gt 0 ] && [ "$naccepted" -lt "$ncells" ] || \
    fail "expected some cells accepted and some rejected"

if ! diff predicted found > /dev/null ; then
    echo "predicted and found differ (pair indices, < predicted, > found):" >&2
    diff predicted found >&2 || :
    exit 1
fi
