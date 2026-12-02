Status: implemented

# Arena: one random stream per seat (#151)

## Objective

The arena plays every deal twice with the teams swapped, so that the luck of
the cards cancels out. The luck of the bots doesn't: the four bots of a match
share one `Random(matchSeed * 2 + side)`, and as soon as one of them draws a
different count of random numbers than the bot in its seat drew in the other
match of the pair, every later decision of every seat sees other numbers.
The two matches of a pair stop being the same game, and «new bot against the
previous one», where the bots differ in a few decisions, carries far more
noise than the change being measured.

`docs/bot-evaluation.md` §6 measured, on 2,000 pairs of today's bot against
the bot before #131:

| Streams | Pairs 0 / 1 / 2 | SE of the pairs | Matches needed |
|---|---|---|---|
| one per match (today) | 252 / 1489 / 259 | 0.57 % | 0.51× Wilson |
| one per seat | 20 / 1943 / 37 | 0.19 % | 0.06× Wilson |

and that the interval printed today (Wilson on matches, as if every match
were independent) is about √2 wider than one computed from the pairs.

**Who uses it**: whoever measures a bot change of M6 (the owner or an agent)
with `tool/eval.dart` / `just arena` / `just bot-issue`.

**What success looks like**: two bots that decide alike play the two matches
of a deal as the same game, so only the decisions that differ decide a pair;
the arena prints an interval that reflects that; «new vs previous» needs a
fraction of the matches for the same precision, measured and recorded.

## What changes

### 1. One random stream per seat (`lib/bots/arena.dart`)

- `seatRandom(matchSeed, seat)` returns `Random(matchSeed * 4 + seat)`, the
  stream the simulation test already uses. Every seat's bot is built with
  its own stream, in both matches of a pair: the bot at seat 0 draws the
  same numbers whether it is A's or B's. Identical bots therefore play the
  two matches of a deal identically and split every pair.
- The deck is unaffected: shuffles come from the engine's own generator in
  `MatchState` (`MatchState.start(seed: matchSeed)`, #12), never from the
  bots' `Random`. Both matches of a pair are still dealt the same cards.

### 2. Mirror matches too (`lib/bots/mirror.dart`)

`playMirror` builds each seat's bot from `seatRandom(seed, seat)` instead of
one `Random(seed)` shared by the four. Why: mirror runs are compared between
bots on the same seeds (hands per match of the new bot against the previous
one, paired by seed, as #131 reported); with shared streams a different count
of draws in one decision changes every later decision of the match, so the
paired difference is noisier than the change. With per-seat streams a mirror
match of a bot on seed `s` is the very match the arena plays for that bot
against itself on seed `s`.

### 3. Not the refit and the drift check (`lib/bots/match_chance_fit.dart`)

`measureScores` keeps one `Random(matchSeed)` for its four bots. It fits
`matchChance` from one bot's matches; it never pairs two bots match by
match, so a shared stream costs it nothing. Keeping it keeps the constants
fitted by #130–#132, the drift test's seeds and outcomes, and the pin of
the score table comparable with what was recorded.

### 4. The interval from the pairs

- `ArenaResult` also counts the outcomes of the pairs: how many deals A won
  in neither match, in one, in both (`pairs`, three counts), kept through
  JSON and `merged`.
- `ArenaResult.interval` becomes the 95 % normal interval of the mean of the
  per-pair scores (0, ½, 1): p ± 1.96·s/√n, with s the sample standard
  deviation of those scores over the n pairs, clamped to 0–1; with fewer than
  two pairs it is 0–1. When every pair ends the same way (identical bots
  split every pair) it is a point: the comparison has no noise.
- `wilson` stays for binomial rates (acceptance of órdagos in the mirror
  report).
- The arena report says the interval comes from the pairs and gives the pair
  outcomes: «95 % over N pairs» and a line «Deals A won in both matches /
  one / neither».

### 5. The cache

The cache key already holds the hash of `lib/bots/arena.dart` and
`lib/bots/mirror.dart` (`measuringFiles`), so every arena and mirror chunk
gets a new key. `cacheSchema` goes to 2 as well: the arena's tallies gain
`pairs`, and an entry without it must never be read back.

### 6. The app's table is not touched

`TablePage` already builds each bot with its own `Random(seed + seat)`, and
nothing at the table compares bots. `MatchController` and saved matches are
unchanged, so a saved match resumes as before.

### 7. No bot decision changes

No file of `StrategicBot`, `HeuristicBot`, `RandomBot` or `Knowledge`
changes. `test/bots/decisions_pin_test.dart` builds its own bots with its
own stream and doesn't go through the arena: it stays as it is, and must
pass untouched. `test/bots/results_pin_test.dart`'s arena pin is recorded
again (other streams, other matches); its score-table pin stays.

## Measurements (in the PR and in `docs/ROADMAP.md`)

On the M4, through the runner, seeds from 0:

1. **Before and after**, for «strategic vs `ref@master`» (identical
   decisions: a null comparison) and «strategic vs `ref@c8d7053`» (the bot
   before #132 and #131: a real difference): the pair outcomes 0 / 1 / 2,
   the win rate, and the width of the Wilson interval (before) and of the
   pairs' interval (before and after), at 2,000, 5,000 and 20,000 matches.
   «Before» is the arena with one stream per match and the pair tallies
   already in; «after» the arena with one stream per seat.
2. **The default size of `just bot-issue`**, set from (1): the «new vs ref»
   runs need as many matches as give a half-width under the effects M6
   measures (most changes land at 50.0–50.3 %); runs whose metrics aren't
   paired (against `HeuristicBot`, style by lead band in the mirror, the
   refit and the drift check) keep 20,000. Measured: 20,000 matches give
   ±0.20 and 5,000 ±0.39 on a real difference, so «new vs ref» keeps
   20,000 too (about a minute each) and the default doesn't change.
3. **The baselines again**: `StrategicBot` against `HeuristicBot` and against
   random, and the mirror figures (hands per match, how matches end), with a
   note that arena and mirror numbers recorded before #151 aren't comparable
   with later ones.
4. `just simulate` (20,000 matches) and `just drift` (the known failures at
   deciles 0 and 9 are `master`'s, untouched by this issue: the refit and
   the drift check don't change).

## Commands

```bash
just arena strategic ref@master 10000      # pairs; 1000 and 2500 come from the cache
just arena strategic ref@c8d7053 10000
just arena strategic heuristic
just arena strategic random
just mirror strategic
just bot-issue
just simulate
just drift
tool/ci.sh
```

## Project structure

- `lib/bots/arena.dart`: `seatRandom`, per-seat bots, pair outcomes, pair
  interval.
- `lib/bots/mirror.dart`: per-seat bots.
- `tool/eval/report.dart`: the arena report's interval and pairs.
- `tool/eval/cache.dart`: `cacheSchema` 2.
- Tests: `test/bots/arena_test.dart`, `mirror_test.dart`,
  `results_pin_test.dart`, `evaluation_test.dart`, and the tool's tests.
- Docs: `docs/ROADMAP.md` (decision for #151, #147's follow-ups),
  `docs/bot-evaluation.md` (§6 done), `AGENTS.md` if a command's default
  changes.

## Code style

As the rest of `lib/bots/` and `tool/eval/`: small top-level functions,
doc comments on public API, no other comments.

## Testing strategy

- **Per seat**: identical bots split every pair of an arena (every pair is
  1, the interval is the point 0.5); a bot's decisions in a seat don't
  depend on how many numbers another seat draws (a bot that draws extra
  numbers in one seat leaves the other seats' moves as they were).
- **Same cards**: covered by identical bots splitting every pair, which
  needs both matches of a deal dealt the same hands.
- **Mirror**: a mirror match of a bot equals the arena match of that bot
  against itself on the same seed.
- **Interval**: known values from pair counts, extremes clamped to 0–1, a
  point when every pair is the same, 0–1 with fewer than two pairs; JSON
  and `merged` keep the pair counts.
- **Workers**: `test/bots/evaluation_test.dart` keeps checking that results
  don't depend on the worker count.
- **Cache**: keys hold schema 2 (and the hash of the arena's code changes
  them anyway), so an entry written before is not read back.
- **Pins**: `results_pin_test.dart` re-recorded; `decisions_pin_test.dart`
  untouched and green.
- `tool/ci.sh`, `just simulate`, `tool/ci.sh all` on the pushed head.

## Boundaries

- Always: measure through the runner, one run at a time; record the numbers
  with their seeds and sizes.
- Ask first: nothing; the owner approved the issue and that every arena
  number changes.
- Never: change a bot's decision rule, the engine, the table, or the refit
  and drift streams; write throwaway runners.

## Success criteria

- Identical bots split 100 % of the pairs; «strategic vs `ref@master`»
  reports 50.0 % with a zero-width interval.
- The pairs' interval of «strategic vs `ref@c8d7053`» at 5,000 matches is
  narrower than the Wilson interval at 20,000 matches before.
- Same seeds, same numbers for any worker count (pinned).
- The reduction in matches for «new vs previous», the new baselines and the
  new `bot-issue` default recorded in `docs/ROADMAP.md`.
- `tool/ci.sh` green; the 20,000-match simulation passes.

## Open questions

None.
