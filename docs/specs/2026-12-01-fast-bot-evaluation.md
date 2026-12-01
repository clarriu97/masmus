Status: implemented

# Evaluate the bots as fast as the hardware allows (#147)

## Objective

Every change to the bots is judged by measurement: arenas of 20,000
duplicate matches, mirror matches by score band, the refit of `matchChance`,
its strict drift check and the 20,000-match simulation. Today they are the
slowest part of an issue: one `StrategicBot` match costs about 100 ms on one
core, the strict runs are single-threaded, each issue writes its own
throwaway parallel runner and copies the previous bot by hand.

The investigation behind this spec is `docs/bot-evaluation.md`; every number
here comes from it. In short:

- 99 % of a match is the bots deciding; 71 % is `Knowledge._deal`, the
  rejection sampling of the unseen hands (a shuffle of 36 cards and a full
  `HandValue` per try). The engine is 0.5 %.
- The same decisions can be reached 6–8× faster (AOT): same random numbers
  drawn in the same order, cards as ints, hand values from a lookup table.
  A prototype played identical move logs on every personality and rule set.
- Matches are independent: isolates in one process scale to every core
  (4 performance + 6 efficiency on the M4) with a result that doesn't depend
  on the worker count.

**Who uses it**: whoever works on a bot issue (the owner or an agent), on
the owner's MacBook Air M4 (10 cores, 16 GB, fanless) and in CI.

**What success looks like**: the set of measurements of one M6 issue takes
minutes instead of hours; every number is reproducible from its seeds; the
previous bot is never copied by hand nor measured twice.

Not in this issue: anything that changes a bot's decisions or the numbers a
measurement gives for the same seeds. Those are follow-up issues (see the
end).

## What is built

### 1. The same decisions, cheaper (`lib/bots/estimate.dart`)

`Knowledge` keeps its API and its answers; its inside changes:

- Cards are ints 0–39 (index in `spanishDeck`); the unseen cards and the
  hand being dealt live in one `Int32List`.
- A hand's value comes from tables indexed by its four effective ranks
  (13⁴ entries per `Kings`, built once from `HandValue` itself): strength for
  grande, chica, pares, juego and punto, tantos, `worthCutting`, and the
  señas it makes at each `SenaMoment` as a bitmask.
- `_deal` shuffles the tail of the list in place with the same algorithm as
  `List.shuffle` and the same `Random`, so it draws exactly the numbers it
  draws today, in the same order, and keeps the same hands. `nextDouble()`
  for the cut bluff is called on the same condition.
- `winChance`, `advantage` and `advantageAfterDrawing` compare those
  strengths in speaking order with ties to the first, as `bestTeam` and
  `enPasoPoints` do. The discard's deals are `Int32List`s shuffled as today.

`bestTeam`, `enPasoPoints` and `worthCutting` stay for their other callers
and as the reference the tables are built from.

### 2. A deterministic parallel core (`lib/bots/evaluation.dart`)

Pure Dart, no Flutter, usable from the runner and from `flutter test`:

```dart
/// Runs [run] on every range on up to [workers] isolates (every core by
/// default) and returns the results in the order of [ranges], whatever the
/// worker count. [onResult] gets each one as it comes, so a runner can cache
/// it at once.
Future<List<R>> inParallel<R>(
  List<(int, int)> ranges,
  R Function(int from, int to) run, {
  int? workers,
  void Function(int index, R result)? onResult,
  void Function(int done)? onProgress,
});

/// [inParallel] over [count] items in ranges of [chunk].
Future<List<R>> inChunks<R>({required int count, required R Function(int, int) run, …});
```

Every run type is a function of a seed range that returns integer tallies,
merged by addition in chunk order: `ArenaResult` (wins and `Style`),
`ScoreTable`, the mirror tallies by score band. Each match already depends
only on its own seed (`Random(seed * 2 + side)` in the arena,
`Random(seed)` in `measureScores`), so the merged result is the one a single
loop gives. A dynamic queue of small chunks keeps the slow efficiency cores
from holding the end of a run.

### 3. One runner (`tool/eval.dart`)

```
dart run tool/eval.dart <run> [options]

runs:
  arena A B           duplicate matches of A against B
  mirror BOT          BOT in four seats: hands per match, órdagos thrown
                      and accepted by score band, matches ended by each kind
  refit [BOT]         fit of matchChance's a and m, calibration by decile
  drift [BOT]         the strict check of test/bots/match_chance_fit_test.dart,
                      to 40 and 30 unless --target says
  issue [--ref REF]   everything one bot issue measures, against REF
                      (default master): see "The measurements of an issue"

options:
  --pairs N           deals of an arena, each played from both sides (10,000)
  --matches N         matches of the other runs (20,000)
  --seed S            first seed; defaults as today's tools and tests
  --target 40|30      rules; other Rules fields keep their defaults
  --workers N         default: every logical core
  --no-cache          play everything again
  --json FILE         also write the raw tallies
  --state DIR         where the cache and the lock live
```

Bots: `strategic[:personality]`, `heuristic[:personality]`, `random`, and
`ref@<git-ref>[:personality]`, the `StrategicBot` of another commit.

- **Hardware**: it reads the cores (`sysctl hw.perflevel0.logicalcpu` and
  `hw.perflevel1.logicalcpu` on macOS, `Platform.numberOfProcessors`
  elsewhere) and memory, and uses every core by default. The report says
  what it ran on and with how many workers.
- **Awake**: on macOS it starts `caffeinate -i -w <its pid>` and stops it
  when it ends; on Linux `systemd-inhibit` if present. If it can't, it says
  so on stderr and goes on.
- **Progress**: on stderr every 10 s: matches done of total, rate, time left
  (from the rate of the last minute), and a warning when the rate drops by a
  third (throttling or another run on the machine).
- **One run at a time**: a lock (a symbolic link, created in one step) in
  `.git/eval/`, shared by every worktree of the repository, makes a second
  runner wait, saying for whom, instead of halving both.
- **Output**: Markdown on stdout, ready for a PR: what was run (bots and
  their code hash, rules, seeds, n), win rates with 95 % Wilson intervals,
  style per hand, hands per match; and the time it took.
- **AOT**: `just` compiles the runner with `dart compile exe` into
  `build/eval/` when its sources changed (a few seconds), since the cheaper
  estimator runs 1.5× faster compiled (17.9 against 27.0 ms per match). The
  runner also works with `dart run`.
- **Workers**: every logical core by default (10 on the M4: 5.5× one core;
  12 gives nothing more), at normal priority (background priority puts the
  efficiency cores at their lowest clock, 5–6× slower).

### 4. Results cache and the previous bot from git

- **Cache**: `.git/eval/cache/` (shared by every worktree), one JSON file
  per chunk, written as soon as the chunk is played. Its key is a canonical
  JSON of: the cache schema, the run kind, the **measuring code** (git's hash
  of the blobs of `lib/game/` and of `bot.dart`, `arena.dart`, `mirror.dart`
  and `match_chance_fit.dart`, always from the working tree), each bot's name
  and personality and the **code of that bot** (the same hash over its file
  and every file of `lib/bots/` it imports, from the working tree or from the
  git ref), the rules, and the chunk's seed range. The file is named by a
  64-bit FNV hash of the key and stores the key, which is compared on
  reading, so a collision is a miss. A ref bot is keyed as the
  `StrategicBot` it is, by its code: «ref vs heuristic» is read back from
  «new vs heuristic» of the issue before, and 40,000 matches after 20,000
  play only the new 20,000. Codes are read when the run starts, before it
  waits for the lock. `--no-cache` ignores the cache.
- **`ref@REF`**: the runner copies `lib/bots/` of `REF` (`git show`) into
  `build/eval/ref-<hash>/`, rewrites its imports so the engine and `Bot` /
  `SeatView` come from the working tree, and runs a generated, compiled
  entry point that registers those bots, passing it the commit it resolved
  so a moving ref can't change in between. It refuses, saying why, when `lib/game/` or
  `lib/bots/bot.dart` differ between `REF` and the working tree: then the
  two bots can't share one engine, and the change isn't a bot change.

### 5. The strict tests

- `test/bots/match_chance_fit_test.dart`: the check moves into
  `lib/bots/match_chance_fit.dart` (`driftFailures(table, target)`), shared
  with `tool/eval.dart drift`. The test keeps its 200 matches per target in
  CI and plays them, and `MATCH_CHANCE_MATCHES` ones, through `inChunks`.
- `test/game/simulation_test.dart`: the seeds are split over `inChunks` when
  `SIMULATION_MATCHES` asks for more than the default 500; a failure still
  names its seed. Its invariants stay in the test.
- `just drift` and `just simulate` run them at 20,000 under `caffeinate`.

### 6. `just` recipes (new `justfile`)

```
just                       # the list
just ci                    # tool/ci.sh (CI keeps calling tool/ci.sh)
just arena A B [PAIRS]     # tool/eval.dart arena, 10,000 pairs by default
just mirror BOT            # tool/eval.dart mirror
just refit TARGET          # tool/eval.dart refit, 20,000 matches
just drift                 # strict drift check, 20,000 per target
just simulate              # SIMULATION_MATCHES=20000 flutter test …
just bot-issue [REF]       # tool/eval.dart issue --ref REF
```

`tool/arena.dart` and `tool/match_chance.dart` become thin aliases of
`tool/eval.dart arena` and `refit` (same arguments and defaults), so the CI
step «Bot arena» and the commands in `docs/ROADMAP.md` keep working.

## The measurements of an issue

`just bot-issue` runs, against `--ref` (default `master`), 20,000 matches
each at 40 (and at 30 where marked), as #129–#132 did:

| Run | Matches | Cached from the issue before |
|---|---|---|
| new vs ref (40, 30) | 2 × 20,000 | no |
| new vs heuristic | 20,000 | no |
| ref vs heuristic | 20,000 | yes |
| mirror new, mirror ref (40) | 2 × 20,000 | ref: yes |
| refit 40, refit 30 (new) | 2 × 20,000 | no |
| drift 40, drift 30 (new) | 2 × 20,000 | the refit's matches when the seeds agree |

## Expected speed-up (M4)

From `docs/bot-evaluation.md` §9, on the M4 Air, hot (it loses ~40 % of
its rate after two minutes under every core):

| Run | Today (tools as they are) | Isolates only | Isolates + cheaper estimator |
|---|---|---|---|
| 20,000-match arena, new vs previous | 32 min | 9.5 min | 1–2 min |
| Strict drift check (40 and 30) | 68 min | ~13 min | ~4–5 min |
| 20,000-match simulation | ~2 min | ~30 s | ~30 s |
| The set of one bot issue | ~4 h 10 min | ~1 h 20 min | ~22 min (~18 min with the cache) |

The implementation measures them again, before and after, and records them
in `docs/ROADMAP.md`.

## Commands

```
flutter pub get
just bot-issue                          # everything a bot issue measures
just arena strategic ref@master 10000
dart run tool/eval.dart arena strategic heuristic --matches 2000 --workers 4
tool/ci.sh                              # unchanged, ~1 min
SIMULATION_MATCHES=20000 flutter test test/game/simulation_test.dart
```

## Project structure

```
lib/bots/estimate.dart            cheaper Knowledge, same answers
lib/bots/evaluation.dart          inChunks: the deterministic parallel core
lib/bots/arena.dart               playArena over a seed range; ArenaResult.add
lib/bots/match_chance_fit.dart    measureScores over a range; driftFailures
tool/eval.dart                    the runner (entry point)
tool/eval/                        hardware, keep-awake, cache, git refs,
                                  progress, Markdown
justfile                          the recipes
test/bots/decisions_pin_test.dart the bots' moves, pinned
test/bots/evaluation_test.dart    inChunks: same results for any workers
test/tool/eval_test.dart          cache keys, ref extraction, report
docs/bot-evaluation.md            the investigation
```

## Code style

As the rest of `lib/bots/`: pure functions of a seed range, no globals, no
comments where names do. The runner's I/O (processes, files, git) stays in
`tool/eval/`, behind small functions the tests call with fakes.

```dart
Future<ArenaResult> arena(BotFactory a, BotFactory b, {required int pairs,
    int seed = 0, Rules rules = const Rules(), int? workers}) async {
  final chunks = await inChunks(
    count: pairs,
    workers: workers,
    run: (from, to) =>
        playArena(a: a, b: b, pairs: to - from, seed: seed + from, rules: rules),
  );
  return chunks.reduce((sum, chunk) => sum..add(chunk));
}
```

## Testing strategy

- **Results don't change** (`test/bots/evaluation_test.dart`): for fixed
  seeds, `playArena`, `measureScores` and the mirror tallies give the same
  numbers in one loop and through `inChunks` with 1, 3 and 10 workers and
  chunks of 1, 7 and 10. And the same numbers as today's code: constants
  recorded from `master` before the change (winsA, hands, style counts, cells
  of the `ScoreTable`) for a few hundred matches.
- **Decisions don't change** (`test/bots/decisions_pin_test.dart`): a hash of
  every move of seeded matches, per personality and rule set (8 or 4 kings,
  40 or 30, with and without señas), recorded from `master` before the
  estimator changes. The same test tells future issues when a change moved
  the bots' decisions. Before merging, the runner compares 20,000 matches
  per personality, old against new, move by move.
- **Estimator tables**: every rank multiset gives the same strengths,
  tantos, `worthCutting` and señas as `HandValue`, `compareHands` and
  `senasFor`.
- **Runner**: cache keys change with code, rules, seeds and bots and not
  with the worker count; a ref with a different engine is refused; progress
  and the time left come from a fake clock; the Markdown report of a small
  run is checked as text.
- `tool/ci.sh` stays near its minute: the default sizes of the simulation
  (500) and the drift test (200 per target) are unchanged.

## Boundaries

- **Always**: same seeds, same numbers, whatever the worker count; every
  report says n, seeds, bots with their code hash, and its intervals; one
  runner at a time; `tool/ci.sh` green.
- **Ask first**: anything that changes a bot's decisions or a measurement's
  numbers for the same seeds (the follow-ups below); new dependencies; the
  sizes CI runs.
- **Never**: a bot that sees more than its seat; measurements run beside
  each other; a cache entry without the code hash of both bots.

## Success criteria

- One runner in the repo does arena, mirror, refit, drift and the set of an
  issue; the throwaway scripts aren't needed.
- Same seeds, same numbers as `master` today and for any worker count,
  pinned by tests.
- Same moves as `master` for the same seeds, pinned by a test and checked on
  20,000 matches per personality.
- Measured on the M4, before and after: a 20,000-match arena, the strict
  drift check, the 20,000-match simulation and `just bot-issue`, recorded in
  `docs/ROADMAP.md`.
- `AGENTS.md` (Commands, Testing) and `docs/ROADMAP.md` updated.

## Follow-up issues (change decisions or numbers; not in #147)

Each is proposed as its own issue, measured as a bot change (or, for the
measurement changes, approved by the owner since past numbers stop being
comparable):

| Proposal | Changes | Expected gain (`docs/bot-evaluation.md`) |
|---|---|---|
| One random stream per seat in the arena | every arena number for the same seeds; no decision | «new vs previous» needs ~1/16 of the matches for the same precision (§6) |
| Interval from the duplicate pairs instead of Wilson on matches | the intervals printed | √2 narrower on «new vs previous», or half the matches (§6) |
| Partial shuffle in `_deal`: draw only the 4 cards a try needs | which hands are sampled (same distribution) | ~2.5–3× per match on top of #147 (§2) |
| Deal hands that agree with declarations and señas directly | which hands are sampled | fewer draws after declarations (§2) |
| Stop sampling a read once it is clearly on one side | borderline decisions | ~1.5–2× (§2) |

## Open questions

1. **The cheaper estimator in #147 or in its own issue?** It changes no
   decision (pinned by a test, checked on 20,000 matches per personality),
   is the largest single gain (6–8× per core) and also makes the bots think
   faster on the phone, but it rewrites the inside of `lib/bots/estimate.dart`
   and `StrategicBot._bestDiscard`. Proposed: in #147, as its own commit.
2. **One random stream per seat in the arena**: the largest saving left
   (1/16 of the matches for «new vs previous»), but every arena number
   changes for the same seeds. Proposed: its own issue right after #147,
   before #133.
3. **20,000-match runs in CI**: proposed to stay local (needed before the
   PR, 5–10× slower on 4 CI cores, and the cache lives on the machine). An
   on-demand CI job can come later.
4. **Hot machine**: the M4 Air throttles. Should the runner, by default,
   pause between the runs of `just bot-issue` to let it cool (costs time,
   gains little: the rate stays ~60 % hot), or run them back to back?
   Proposed: back to back, reporting the rate.
