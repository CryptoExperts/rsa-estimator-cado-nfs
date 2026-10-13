# Strategy files: writing, testing, improving

`las -file-cofact X.st` replaces the default cofactorization strategy by a
table: for each pair of cofactor sizes, which methods to run, on which
side, in which order. This file says how to write one and how to tell
whether it is better than what you had. The rest of this directory (see
README) is a generator; nothing below requires it.

## 1. The format

    # comments anywhere; brackets and parentheses are optional,
    # newlines are not significant
    [r0=0, r1=96] : (p = 0.0, t = 0.0)
    [S1: PM1, 1200, 16000 ] [S1: ECM-TM12, 200, 12000 ]
    [S1: ECM-TM12, 500, 36000 ] [S1: STOP, 0, 0 ] [S1: MPQS, 0, 0 ]

- `[r0=, r1=]`: the bit lengths of the cofactors left after trial
  division. `(p, t)` is informational.
- `[S<side>: NAME, B1, B2]`, NAME one of `PM1`, `PP1-27`, `PP1-65`,
  `ECM-M12`, `ECM-M16`, `ECM-B12`, `ECM-TM12`, optionally with a curve
  parameter (`ECM-B12(11)`); a bare ECM name takes the next parameter of
  the default sequence. `MPQS` ignores B1 and B2.
- Methods run in the order of the file, the two sides interleaved as
  written. A side gives up after its last method, and a side that gives
  up loses the pair: the side most likely to fail should come first.
- `[S1: STOP, 0, 0 ]` after a method: if side 1 has not split by then,
  give up. The methods after it only finish the composites left after a
  split.
- A cell that is not in the file rejects the pair, unless neither side
  needs factoring. A file that leaves cells out also drops, right after
  the sieve, the survivors whose estimated sizes are not within 6 bits
  below / 4 bits above an accepted cell.
- `define NAME ...` / `use NAME` are macros. Examples:
  `tests/sieve/F9.st`, `tests/sieve/ecm/example1.st`.

mfb0/mfb1 still bound the cells that can be reached, and lambda0/lambda1
the number of survivors. `-adjust-strategy` is unrelated (it is about the
shape of the sieve region).

## 2. A starting point

- The default strategy, written out cell by cell, behaves as no file at
  all; `facul_strategy_oneside::default_strategy(n)` gives its chain with
  n curves. Drop cells or shorten chains from there.
- An existing table, translated (for instance one from another siever;
  mind the order of the sides in its parameter files).
- A per-cell choice of prefixes of the default chain (Kleinjung's rule,
  section 5), from a calibration dump (section 3):

      cofactoring_trajectories -in cal.dump -out traj -times times \
          -lim0 ... -lpb0 ... -mfb0 ... (same for side 1) -ncurves 40
      strategies_from_trajectories -traj traj -times times -C0 $C0 -out X.st

  This works where the default chain is the right family of methods: up
  to three large primes and 126-bit cofactors, say. In the
  more demanding four large primes setting, a few curves with B1 from 200
  to 1500, a `STOP` and a quadratic sieve do better.
  The test `F9_strategies_pipeline` runs this chain.

## 3. A calibration sample

1. Special-q in the q range the file is for, and *not* the ones you will
   evaluate on (per-cell choices overfit their own sample).
2. A strategy file that accepts every cell with one cheap method per side,
   for instance `[S0: PM1, 30, 100 ] [S1: PM1, 30, 100 ]` for all r0 <=
   mfb0, r1 <= mfb1. Not an empty file: it would drop nearly all survivors
   before they are seen.
3. mfb and lambda as wide as anything you mean to try.
4. Two las runs on the same special-q:
   - with `-dump-cofactors cal.dump`, which writes the pairs entering the
     cofactorization (one `a b N0 N1` line each). This serializes las on
     its output lock: do not time this run.
   - with `-T`, for C0, the cost of producing the pairs: total cpu time
     minus the last term of `factor (... + ... + X)`.

A calibration sample can take multiple hours to create.

## 4. Replaying offline

    replay_cofactoring -in cal.dump -lim0 ... -lim1 ... -lpb0 ... -lpb1 ... \
        -mfb0 ... -mfb1 ... -file-cofact X.st -t $(nproc) \
        -cells X.cells -smooth X.smooth

prints the pairs, the smooth ones, and the cpu time. `-cells` writes
`r0 r1 calls smooth time` (cpu seconds) per cell, `-smooth` the indices of the
smooth pairs (to compare two files). It runs `facul_all()` as las does:
same relations, and cpu times within a few percent of las's. Use all
hardware threads: at full load, timings repeat to 1-2%; at half load they
drifted by 10%. Replaying the first lines of a dump is also the quickest
syntax check of a file.

## 5. Improving the file

The criterion is Kleinjung's: with T the cpu time of the whole run and Y
its relations, a relation is worth T/Y; a cell, or a method in a cell, is
worth keeping if it brings relations for less.

- **Side order.** Which pairs are smooth does not depend on the order of
  the methods in a cell, only the time does. Cut each side's chain into a
  head (up to `STOP`, or before the first `MPQS`) and a tail, replay the
  six orderings (h0 h1 t0 t1, h1 h0 t1 t0, c0 c1, ...), and keep the
  fastest one per cell. This can reduce timing by about a third on large
  experiments. `refine_strategy_file -reorder` does this.
- **Cells that do not pay.** Drop a cell when, over its 5x5 neighbourhood
  (single cells are too noisy), the replay spends more than 1.4 T/Y per
  smooth pair. It can be worth a few % in cpu time per relation, at a
  very marginal cost in yield. `refine_strategy_file -prune 1.4 -C0 $C0`
  does this.

      refine_strategy_file -in cal.dump -lim0 ... (as replay_cofactoring) \
          -file-cofact X.st -out Y.st -reorder -prune 1.4 -C0 $C0 -t $(nproc)

  Reorder before pruning: the pruning uses the times of the reordered
  file. The test `F9_strategies_pipeline` runs both.
- **Methods.** ECM-TM12 has precomputed chains for B1 = 105, 115, ...,
  1021, 256, 315, 512. `MPQS` is `mpqs_doit()`, which is slow.  And
  cofactors above 126 bits go through the mpz layer (an ECM curve costs
  about 10 times what it does at 126 bits). This calls for code
  improvements.

## 6. Testing in las

- The same special-q for both files (a `-todo` file, or `-q0 -q1
  -random-sample N -seed S`), none from the calibration, on the same
  node, one run after the other.
- Compare relations, cpu-s per relation (blind to the tail of the run),
  wall-clock times threads per relation, and the `factor` cpu.
- Several q slices; every machine type you will run on (relative costs
  differ: on Skylake-SP the cofactorization weighs twice what it does on
  Zen 4c, and the best pruning threshold moves).
- Noise: about 1% in relations between seeds, a few percent in wall time
  between nodes.

## 7. Are the new relations worth it?

More relations per second is not the goal. A file that accepts other
cells changes which relations you get, and the matrix with them: check
with `scripts/estimate_matsize/estimate_matsize.sh` on the same q range.
On RSA-240, three large primes on side 0 with a generated file gave 3%
more relations and a 1.65% smaller matrix. On DLP-240, `-batchmfb1 105`
gave 22% more relations and a matrix 31% larger at equal relation count.
