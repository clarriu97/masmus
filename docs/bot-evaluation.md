# Evaluating the bots fast: the investigation (#147)

What it costs to measure the bots, where the time goes, and what makes it
cheaper on the owner's machine and in CI, with the measurements behind each
choice and the options discarded. The design that follows from it is
`docs/specs/2026-12-01-fast-bot-evaluation.md`.

## The machine and how it was measured

- **Machine**: MacBook Air (Mac16,12), Apple M4, 10 cores (4 performance, 6
  efficiency), 16 GB, **fanless**. Dart 3.13.4, Flutter 3.47.5.
- **Code**: `master` at 96a9318 (#131 and #132 in).
- **Workload**, unless said otherwise: `measureScores` (El Calculador
  `StrategicBot` in all four seats, to 40, 8 reyes, señas), the run behind
  the refit and the drift check. Arenas against `HeuristicBot` cost about
  half per match, since two seats decide almost for free.
- **Method**: one measurement at a time, under `caffeinate -i`, with 30 s
  between runs. Prototypes in `tasks/bench/` (local working state, not
  committed; the implementation turns each into a test or a run of the
  runner). Sizes are hundreds or a few thousand matches and are
  extrapolated; one full 20,000-match run per kind confirms the
  extrapolation.
- **Fingerprints**: every parallel run prints a hash of its merged result,
  and every comparison of two implementations compares the full move log.

## Summary

| | One core | Every core (10 workers) |
|---|---|---|
| Today's code, JIT (`dart run`) | 97 ms/match | 21.6 ms (cool) → 28.5 ms (20,000 matches, hot) |
| Today's code inside `flutter test` | 115 ms/match | — |
| Same decisions, cheaper estimator, AOT | 17.9 ms/match | 3.3 ms (cool) → 6.2 ms (20,000 matches, hot) |

- **Where the time goes**: 99 % in the bots, 0.5 % in the engine. 71 % of
  everything is `Knowledge._deal`, the rejection sampling of unseen hands:
  each try shuffles all 36 unseen cards (27 %) and builds a full `HandValue`
  (44 %: a map for the pares, a sort, an unmodifiable list).
- **The same decisions can be 6–8× cheaper**: same random numbers in the
  same order, cards as ints, hand values from a table. A prototype played
  the same moves as `master` on every personality and rule set tried, and the
  same 20,000-match `ScoreTable` (§2).
- **Every core**: isolates in one process, a queue of small chunks merged in
  order, give the same result for any worker count and 5.5× one core at 10
  workers; processes give the same throughput and nothing more (§3).
- **The machine is fanless**: under all cores the rate falls by 40 % after
  about two minutes and stays there (§3.4). Long runs are measured hot.
- **Fewer matches for the same answer**: the duplicate format already halves
  the variance of «new vs previous» (the Wilson interval on matches ignores
  it), and one random stream per seat would cut it to 6 % (§6). Both change
  reported numbers, so they are proposals, not part of #147; #151 did both
  (see the end).
- **GPU and SIMD: no**. A Metal round trip costs as much as a whole decision
  on the CPU, decisions are sequential, and the hot loop is a serial random
  number generator whose sequence the decisions depend on (§5).
- **The set of measurements of one bot issue**: about 4 h today, as the
  tools stand, one run at a time; about 20 min with everything above and a
  cache of the previous bot's results (§9).

## 1. Profile of a match

`tasks/bench/bench.dart` times every `choose` by kind of decision, the
engine (`MatchState.play`, `nextHand`) and `SeatView.of`; 200 matches, JIT:

| Decision | Per match | Each | Share of the match |
|---|---|---|---|
| Mus | 18.3 | 145 µs | 2.8 % |
| Opening a lance | 50.3 | 949 µs | 50.2 % |
| Answering an envite | 33.0 | 826 µs | 28.7 % |
| Discard | 3.7 | 4,582 µs | 17.6 % |
| Engine + `SeatView` | | | 0.6 % |

97 ms per match, 8.2 hands. The `matchChance` figure of 65 ms in #130 was the
bot before #131 and #132.

The VM's CPU profiler (`tasks/bench/profile.dart`, through `vm_service`,
100 matches, inclusive time):

| Function | Inclusive |
|---|---|
| `Knowledge.winChance` | 77.5 % |
| `Knowledge.sampleOthers` → `_deal` | 72.0 % → 70.9 % |
| `HandValue(...)` (of which `_pares`, a map per hand: 23.3 %) | 44.3 % |
| `List.shuffle` (of which `Random.nextInt`: 21.3 %) | 26.7 % |
| `StrategicBot._bestDiscard` | 16.4 % |
| maps, iterators, list copies (spread over the above) | ~30 % |

`_deal` deals a hand and keeps it only if it agrees with what that seat
declared at pares and juego, with the partner's señas and, mostly, with a
cut: up to 100 tries (400 for the partner). Every try shuffles the whole list
of unseen cards and evaluates the hand from scratch.

- **The simulation** (`test/game/simulation_test.dart`, random bots, a JSON
  round trip after every move): 2,000 matches in 11 s inside `flutter test`,
  5.5 ms per match, so 20,000 take about 2 min. It isn't the bottleneck.
- **Asserts** cost nothing measurable (`--enable-asserts`: 93 ms per match).
- **`flutter test`** runs the same code 19 % slower than `dart run`: 115 ms
  per match.

### JIT against AOT

| | JIT (`dart run`) | AOT (`dart compile exe`) |
|---|---|---|
| Today's code | 97 ms | 101–103 ms |
| Cheaper estimator (§2) | 27.0 ms | 17.9 ms |

Today's code, full of maps, closures and generic lists, runs a little better
JIT. Once the hot loop is ints and typed lists, AOT is 1.5× faster than JIT.
Compiling the prototype takes about 1 s. Both give the same results.

## 2. The same decisions, cheaper

Prototype: `FastKnowledge` and `FastStrategicBot` (`tasks/bench/`), a copy of
`StrategicBot` whose `Knowledge` keeps every answer:

- Cards are ints 0–39; unseen cards and the hand being dealt live in one
  `Int32List`.
- A hand's value comes from tables indexed by its four effective ranks
  (13⁴ entries per `Kings`, built once from `HandValue` itself): strength in
  each lance, tantos, `worthCutting`, señas at each moment as a bitmask.
- The tail of the list is shuffled in place with `List.shuffle`'s algorithm
  and the same `Random`: the same numbers are drawn in the same order, so the
  same hands are kept. `nextDouble()` for a cut is drawn on the same
  condition.
- Winners are compared in speaking order with ties to the first, as
  `bestTeam` does.

**It plays the same moves.** Move logs of 200 matches compared move by move
(AOT, seeds 5000–5199), and arenas against `HeuristicBot`:

| Personality | 8 reyes, 40 | 4 reyes, 30 | sin señas | Arena |
|---|---|---|---|---|
| El Calculador | identical, 6.1× | identical, 5.8× | identical, 7.8× | same wins and hands |
| El Prudente | identical, 6.5× | identical, 6.7× | identical, 8.3× | same |
| La Temeraria | identical, 5.6× | identical, 5.2× | identical, 6.6× | same |
| El Farolero | identical, 5.8× | identical, 5.4× | identical, 7.2× | same |

About 80,000 decisions per row. And the 20,000-match `ScoreTable` of the
refit at 40 (seeds 1–20,000) hashes the same with both bots.

**What is left** (profile of the prototype, JIT): 69 % is drawing random
numbers (`Random.nextInt`), 11 % `_deal` itself, 7 % the table key. The
floor for these decisions is `dart:math`'s generator: every try still
shuffles 30–36 cards to look at four.

### Cheaper still, with other decisions (follow-ups, not #147)

Each of these changes which hands are sampled or how many, so it changes
individual decisions and must be measured as a bot change (arena against the
bot before, same deals):

| Idea | What it changes | Expected gain |
|---|---|---|
| Partial shuffle: draw only the 4 cards a try needs | other samples, same distribution | the 69 % of random draws falls ~8× → about 2.5–3× per match |
| Deal hands that agree directly instead of rejecting (sample from the hands consistent with declarations and señas) | other samples, same distribution; far fewer draws after declarations | on top of the above, mostly in juego and pares |
| Stop sampling when the read is clearly on one side of every threshold (sequential test on the 80 samples) | fewer samples, a few borderline decisions move | opening and answering are 89 % of the prototype's time; ~1.5–2× |
| Fewer discard deals (60 + 400) | discards near ties | the discard is 6 % of the prototype: < 1.1× |
| Cache hand values across decisions | nothing (the table already does it) | — |

## 3. Every core

### 3.1 Isolates, chunks and determinism

`tasks/bench/par.dart`: a queue of chunks of 10 matches, each run by
`Isolate.run` (all isolates share one isolate group, so JIT code is shared),
at most W at a time, results stored by chunk index and merged in that order.
Every match depends only on its seed, so the merged result is the same for
any W: the hash of the merged `ScoreTable` was the same for 1, 2, 3, 4, 5, 6,
8, 10 and 12 workers in every run below. A dynamic queue of small chunks
matters on this chip: a static split leaves the efficiency cores holding the
end of the run (in `flutter test`, a static split of 10 × 40 matches gave
3.5× instead of 5×).

### 3.2 Scaling (cool machine)

Today's code, JIT, 200–400 matches per point:

| Workers | 1 | 2 | 3 | 4 | 5 | 6 | 8 | 10 | 12 |
|---|---|---|---|---|---|---|---|---|---|
| Matches/s | 9.9 | 19.7 | 26.2 | 33.7 | 34.7 | 37.6 | 41.9 | 46.2 | 46.3 |

Cheaper estimator, AOT, 3,000 matches per point:

| Workers | 1 | 2 | 4 | 6 | 8 | 10 | 12 |
|---|---|---|---|---|---|---|---|
| Matches/s | 55.8 | 109.6 | 194.3 | 236.7 | 277.1 | 307.6 | 313.3 |

- **Performance against efficiency cores**: the four performance cores give
  3.5× one core; the six efficiency cores together add about 1.6 performance
  cores more (each ≈ 0.25–0.3 of a performance core). 10 workers is the best
  setting; 12 gives nothing more. Under `taskpolicy -b` (efficiency cores at
  background priority) one worker runs 5.2–6× slower than on a performance
  core, which also shows the clock background priority gets: the runner must
  not lower its own priority.
- **Isolates against processes**: 10 AOT processes of 300 matches each took
  9.3 s for 3,000 matches; 10 isolates 9.8 s. The same, within noise.
  Processes add work (seed ranges on the command line, results through files,
  a merge step) and gain nothing: isolates.
- **Memory**: 60 MB resident for one worker, 135 MB for ten (AOT, cheaper
  estimator), 88 MB for ten with today's code. About 8 MB per worker: memory
  never limits this.

### 3.3 Inside `flutter test`

`Isolate.run` works inside `flutter test` as in `dart run`: 10 isolates
played 400 matches at 33 ms per match of wall time against 115 ms on one
isolate (a static split; a queue would do better). The strict runs can use
every core from the test itself, so the test files keep their checks. Not
chosen: sharding into many test files for `--concurrency` (files are
coarse, the split is static and the merge would need a file per shard), and
running the heavy part only in a separate tool the test merely checks
(two places to keep in sync). The drift check's logic moves into
`lib/bots/match_chance_fit.dart` so the runner can apply the very same
check.

### 3.4 Throttling: the machine is a fanless MacBook Air

20,000 matches with 10 workers, rate every 30 s (cumulative, and the last
30 s):

| | Start | 2 min | 4 min | 9 min | Total |
|---|---|---|---|---|---|
| Today's code (AOT) | 49.0/s | 46.0/s (cum.) | 40.8/s | 35.4/s (cum.), 29/s now | 570 s |
| Cheaper estimator (AOT, started warm) | 244.7/s | 162.7/s (cum.), 99/s now | — | — | 125 s |

Under every core the M4 Air loses about 40 % of its rate after two minutes
and stays there. So: short runs are measured cool and long ones hot; the
runner reports its rate as it goes and warns when it falls; and runs
measured one after another heat each other (the second run above started at
245/s instead of 308/s after the first). Running two measurements at once
only splits the same, throttled throughput, as the earlier issues saw.

## 4. Inside the strict tests

| Run | Today | With isolates | With isolates and the cheaper estimator |
|---|---|---|---|
| `MATCH_CHANCE_MATCHES=20000` (40 and 30) | 68 min (single-threaded in `flutter test`; 43–47 min with the bot of #130) | ~12 min | ~4–5 min (through the runner, AOT) |
| `SIMULATION_MATCHES=20000` | ~2 min | ~30 s | — (random bots) |

CI keeps its default sizes (200 matches per target, 500 simulated): they
are what `tool/ci.sh` runs in about a minute.

## 5. GPU and SIMD

- **Metal**: an empty 512-thread compute dispatch, committed and waited
  for, costs 165 µs on the M4 (`tasks/bench/metal/latency.swift`, 5,000
  dispatches). With the cheaper estimator a whole decision costs ~170 µs on
  one core (105 per match in 17.9 ms). A decision can't be sent to the GPU
  for less than it costs to make it, and decisions are sequential: each needs
  the move before. Batching across thousands of matches would mean writing
  the engine and the bots again in a shading language. **No.**
- **SIMD** (`Int32x4`, `Float32x4`): what is left is a serial generator
  (each number depends on the one before, and the decisions depend on that
  exact sequence), table lookups and branches on 4 hands. There are no
  lanes to fill. **No.**
- **Accelerate through FFI**: nothing in the workload is linear algebra or
  signal processing; the FFI call alone would cost more than a hand
  evaluation from the table. **No.**

## 6. Statistics that need fewer matches

`tasks/bench/pairs.dart` records the outcome of every duplicate pair (A won
both matches of the deal, one, or none), 2,000 pairs (4,000 matches) per row.
«new» is today's `StrategicBot`, «base» the bot before #131 (the one #131
compared against), «crn» gives every seat its own random stream
(`Random(seed * 4 + seat)`) instead of one stream per match:

| A vs B | Streams | A wins | Pairs 0 / 1 / 2 | SE as Wilson assumes | SE of the pairs | Matches needed |
|---|---|---|---|---|---|---|
| new vs base | arena (today) | 50.2 % | 252 / 1489 / 259 | 0.79 % | 0.57 % | 0.51× |
| new vs base | per seat | 50.4 % | 20 / 1943 / 37 | 0.79 % | 0.19 % | **0.06×** |
| new vs heuristic | arena (today) | 64.5 % | 191 / 1036 / 773 | 0.76 % | 0.70 % | 0.87× |
| new vs heuristic | per seat | 64.1 % | 187 / 1060 / 753 | 0.76 % | 0.70 % | 0.85× |

- **The duplicate format already helps more than reported**: the Wilson
  interval treats 20,000 matches as independent; on «new vs previous» the
  variance of the pairs is half of that. An interval from the pairs would be
  √2 narrower for the same matches, or as wide with half of them. It changes
  the intervals printed (not a single match), so it is a proposal.
- **One random stream per seat** makes a deal's two matches nearly the same
  game when the bots are nearly the same, and only the decisions that differ
  decide the pair: 97 % of pairs split. «New vs previous» would need 1/16 of
  the matches for the same precision. It changes which random numbers each
  bot gets, so every arena number changes for the same seeds (not the bots'
  decisions in a given position): a proposal for its own issue, with the
  owner's OK, since past numbers stop being comparable.
- **Against `HeuristicBot`** neither helps much: the bots are too different.
- **Sequential tests** (stop when the interval is decided): M6's criterion is
  «not worse than the bot before on the same deals», and most M6 changes
  land at 50.0–50.3 %. A sequential test stops early only when the
  difference is clear, so it wouldn't shorten the typical run. With
  variance reduction, the fixed-size run is already short.
- **How many matches each M6 criterion needs**, at today's variance, for a
  95 % half-width h on a rate near 50 %: 20,000 matches give h = 0.69 %
  (Wilson) or 0.49 % (pairs); h = 1 % needs 9,600 matches (Wilson) or 4,900
  (pairs). Style metrics by score band (acceptance of órdagos with some pair
  at 30+) have far fewer events per match and need the 20,000 regardless.

## 7. Reuse: a cache, and the previous bot from git

Each M6 issue measured the previous bot again against `HeuristicBot` and in
mirror matches, numbers the issue before had already produced, and froze a
hand copy of it outside git (`baseline_bot.dart`, renamed class, own copy of
`match_chance.dart`).

- **Key**: what decides a result is the code of both bots and of the
  engine, the personality, the rules, the seeds and the run kind. The code
  is identified by the blob hashes of every file under `lib/bots/` and
  `lib/game/`, read from the working tree or from a git ref, which agree
  whenever the content does. A cache entry per chunk lets a run be extended
  (20,000 → 40,000) or resumed after a crash.
- **Size**: a chunk's tallies are a few hundred bytes (a `ScoreTable` a few
  KB); an issue's runs, a few MB.
- **The previous bot from a ref**: `lib/bots/` uses relative imports, so a
  copy of `git show <ref>:lib/bots/*` placed beside the working tree, with
  `../game/` and `bot.dart` pointed at the working tree's engine and
  interfaces, runs the old bot in the same matches as the new one. It only
  makes sense when `lib/game/` and `bot.dart` are the same at both commits;
  otherwise the two bots can't share an engine. Checked on #131: its
  baseline was exactly `master`'s `strategic_bot.dart` and
  `match_chance.dart` renamed.

## 8. CI

- **Runners**: the repo is public, so `ubuntu-latest` has 4 cores and 16 GB
  and `macos-latest` 3 cores (M1) and 7 GB.
- **Today**: the `test` job runs `tool/ci.sh unit` in 3 min 7 s (with
  coverage) and then «Bot arena» (`dart run tool/arena.dart`, 500 matches
  against `HeuristicBot`) in 58 s: 116 ms per match, about twice the M4's
  59 ms.
- **With the runner**: the same arena on 4 cores with the cheaper estimator
  should take a few seconds. The default sizes of the simulation (500) and
  the drift test (200 per target) stay, so `tool/ci.sh` stays near its
  minute locally.
- **What stays local**: the 20,000-match runs. On 4 CI cores at half the
  speed they would take 5–10× longer than on the M4, they need the cache of
  the previous bot, and their numbers go into the PR before it is opened.
  A scheduled or on-demand evaluation job on CI could come later if the owner
  wants numbers without his machine (open question).

## 9. The whole: what one bot issue costs

The set of #131 (all at 40 unless said, 20,000 matches each): new vs
previous at 40 and 30, new and previous against `HeuristicBot`, mirror
matches of new and previous, the refit at 40 and 30, the strict drift check
at 40 and 30, and the simulation. In units of a four-`StrategicBot` match at
40 (a match against `HeuristicBot` costs 0.6 of one; a match to 30, 0.77):
about 170,000 units.

| Run | Today (tools as they are, one at a time) | Isolates only | Isolates + cheaper estimator (AOT) |
|---|---|---|---|
| 20,000-match arena, new vs previous | 32 min (single thread) | 9.5 min (measured hot) | 1–2 min (65 s cool, 125 s hot) |
| Strict drift check (40 and 30) | 68 min (`flutter test`, one isolate) | ~13 min | ~4–5 min |
| 20,000-match simulation | ~2 min | ~30 s | ~30 s |
| The whole set of one issue | ~4 h 10 min | ~1 h 20 min | ~22 min; ~18 min with the previous bot's runs cached |

«Today» counts `tool/arena.dart` and the mirror and arena scripts
single-threaded, `tool/match_chance.dart` on isolates, and the drift test
single-threaded in `flutter test`; the earlier issues cut it with throwaway
`xargs -P 10` runners. The «after» columns use the hot rates of §3.4
(~30/s and ~130/s on average over long runs). With one random stream per
seat (§6), «new vs previous» would need 1/16 of its matches, the largest
remaining saving, left to its own issue.

## Discarded, and why

| Option | Why not |
|---|---|
| Processes instead of isolates | Same throughput (9.3 s against 9.8 s for 3,000 matches), more plumbing |
| AOT with today's code | 4 % slower than JIT; AOT pays only with the cheaper estimator |
| GPU (Metal) | A dispatch round trip (165 µs) costs a whole decision; decisions are sequential |
| SIMD / FFI to Accelerate | Serial random generator and branches; no vector work, FFI overhead |
| Sharding the strict tests into files | Coarse static split, slow efficiency cores hold the end, harder merge |
| Background priority for long runs | Efficiency cores at their lowest clock: 5–6× slower per worker |
| More workers than cores | 12 workers = 10 workers |
| Sequential stopping of the arena | Typical M6 changes are near 50 %: it wouldn't stop early |
| Running the 20,000-match runs in CI | 5–10× slower on 4 cores, and needed before the PR anyway |

## After: measured with the implementation (#147)

On the same M4, 20,000 matches each, one run at a time:

| Run | Before | After |
|---|---|---|
| Arena, `StrategicBot` vs `HeuristicBot` | 1,157 s (`tool/arena.dart`, one core) | 39 s (`just arena`, AOT); 64 s (`tool/arena.dart`, JIT, every core) |
| Strict drift check, 40 and 30 | 4,272 s (`flutter test`, one isolate) | 119 s (`just drift`) |
| Simulation | 118 s | 37 s (`just simulate`) |
| Refit to 40 | ~540 s (isolates, today's estimator) | 83 s |
| Mirror matches of `master`'s bot / of the new one | 535 s / — | — / 82 s |
| `just bot-issue` | ~4 h (sum of the runs, one at a time) | 1,790 s against `master`'s slow bot (its runs take 23 of the 30 min); ~10 min once both bots are fast; 3 s fully cached |

The old and the new `StrategicBot` played 20,000 matches per personality
(seeds 0–19,999, to 40) identically, every hand's cards, discards and log
hashed per chunk of 20: 1,000 of 1,000 chunks equal for each of the four.
With 10 workers the old bot took 405–588 s per personality, the new one
70–93 s (5.8–6.3×). The arena gives the same 64.9 % (64.3–65.6) before and
after; the new bot against `master`'s wins exactly 50.0 %, as identical
bots must on duplicate deals.

## After: one random stream per seat and the pairs' interval (#151)

Spec: `docs/specs/2026-12-02-arena-stream-per-seat.md`. The arena and the
mirror runs give every seat its own stream, `Random(matchSeed * 4 + seat)`,
the same in both matches of a deal; the refit and the drift check keep one
stream per match (they fit one bot and pair nothing). The arena's interval
comes from the pairs. Measured on the M4, seeds from 0, «before» with one
stream per match (the arena of #147 with the pair counts added), «after»
with one per seat; half-widths of the 95 % interval in points:

| A vs B | Matches | Streams | A wins | Pairs 2 / 1 / 0 | Wilson on matches | From the pairs |
|---|---|---|---|---|---|---|
| strategic vs `ref@master` (identical) | 2,000 | per match | 49.8 % | 124 / 748 / 128 | ±2.19 | ±1.56 |
| | 5,000 | per match | 50.0 % | 315 / 1,870 / 315 | ±1.39 | ±0.98 |
| | 20,000 | per match | 50.0 % | 1,255 / 7,485 / 1,260 | ±0.69 | ±0.49 |
| | 2,000 | per seat | 50.0 % | 0 / 1,000 / 0 | ±2.19 | 0 |
| | 5,000 | per seat | 50.0 % | 0 / 2,500 / 0 | ±1.39 | 0 |
| | 20,000 | per seat | 50.0 % | 0 / 10,000 / 0 | ±0.69 | 0 |
| strategic vs `ref@c8d7053` (before #131 and #132) | 2,000 | per match | 50.5 % | 136 / 738 / 126 | ±2.19 | ±1.59 |
| | 5,000 | per match | 50.6 % | 335 / 1,858 / 307 | ±1.39 | ±0.99 |
| | 20,000 | per match | 50.5 % | 1,361 / 7,379 / 1,260 | ±0.69 | ±0.50 |
| | 2,000 | per seat | 51.0 % | 30 / 959 / 11 | ±2.19 | ±0.63 |
| | 5,000 | per seat | 50.8 % | 70 / 2,399 / 31 | ±1.39 | ±0.39 |
| | 20,000 | per seat | 50.7 % | 280 / 9,578 / 142 | ±0.69 | ±0.20 |

- **Identical bots** now play both matches of every deal as the same game:
  every pair splits and the interval is a point. Before, a quarter of the
  pairs went to one side by the bots' luck alone.
- **A real difference** (the two issues between `c8d7053` and today): 96 %
  of pairs split; the variance per match is 8 % of what Wilson assumes, 16 %
  of what the pairs gave before. «New vs previous» needs about 1/6 of the
  matches of the pairs' interval with one stream per match, and 1/12 of
  what the Wilson interval printed until now claimed: 2,000 matches give
  ±0.63, as 20,000 gave ±0.69 before. §6 had estimated 1/16 against the
  bot before #131, a smaller difference (fewer decisions differ, more pairs
  split).
- **Against `HeuristicBot` and random** the bots are too different to share
  much: their intervals barely move.

## Where the tantos come from (#157)

`just mirror` ends with a breakdown of the matches it plays: hands per
match by quantile, the tantos of every hand counted without an accepted
órdago by lance and source (en paso, querido, «no quiero», pares, juego
and punto), envites and raises per lance, rounds of mus per hand, and how
often the thrower won the órdago that ended a match. Its sources add up to
the scores (`test/bots/mirror_test.dart`). What it showed, and the
comparison with real play: `docs/specs/2026-12-05-match-length.md`.
