Status: implemented

# The chance of winning the match from the score (#130)

## Objective

The bots' only notion of the score is `_continuing`
(`lib/bots/strategic_bot.dart`): `(0.5 + lead / target).clamp(0.05, 0.95)`,
linear in the lead, blind to how much is left and to who is mano. 35–30 and
5–0 both give 0.625; measured, 35–30 is worth about 0.74 and 5–0 about 0.6.

This change adds a pure function that gives the chance of winning the juego
from the score, the model the research fitted on 20,000 matches of the
current bots, and a tool to measure and refit it. **It changes no decision**:
it is the base that #131 (replacing `_continuing`), #132, #133 and #136 build
on.

Model (research, `tasks/endgame-research.md` §2.3, fitted by maximum
likelihood on 1-tanto cells, calibrated by decile within ±0.01 at 40):

```
P(win) = σ((a·(needThem − needUs) + m·s) / √(needUs + needThem))
needUs = target − us, needThem = target − them
s = +1 if our pair is mano, −1 otherwise
a = 0.781, m = 0.090
```

## The function

`lib/bots/match_chance.dart`:

```dart
const matchChanceConstants = <int, ({double a, double m})>{
  30: (a: 0.784, m: 0.138),
  40: (a: 0.755, m: 0.116),
};

double matchChance(
  int us,
  int them,
  int target, {
  required bool mano,
  double? a, // defaults to the target's constants
  double? m,
});
```

As built: the measurement at 30 (below) asked for constants per target, and
the refit at 40 on 20,000 matches moved `a` from the research's 0.781 to
0.755.

- **Inputs.** `us` and `them` are the two pairs' tantos in the current juego,
  seen from the pair asking; `target` is `Rules.target` (30 or 40).
- **`mano`** is whether the asking pair holds the mano **of the hand dealt at
  that score**. That is how the table was measured: the score and the mano at
  each deal. A caller evaluating a score that only exists after the current
  hand (for instance after a «no quiero» or an órdago) passes the mano of the
  next hand; working that out is the caller's job (#131 and on).
- **At and beyond the target.** `us >= target` → `1.0`; `them >= target` →
  `0.0`. Scores beyond the target are legal input (a hypothetical
  `them + give`). Both pairs at or beyond the target, or a negative score, is
  a caller's bug: an `assert`, no fallback value.
- **Range.** Strictly between 0 and 1 while both pairs are short of the
  target.
- **Symmetry.** `matchChance(x, y, t, mano: b) == 1 − matchChance(y, x, t,
  mano: !b)` for every score, the edges included (exact up to floating
  point: σ(−z) = 1 − σ(z)).
- **Monotonicity.** Non-decreasing in `us`, non-increasing in `them`, strictly
  while both are short of the target. It holds for any `a > m/4 > 0` (the
  derivative in `needUs` has the sign of `−(a·needUs + 3a·needThem + m·s)`),
  so the fitted values keep it.
- **Mano.** `mano: true` is never worse than `mano: false` at the same score.
- **Target as a parameter.** The model depends only on what is left, so the
  same formula serves 30 and 40. Whether the same `a` and `m` do is checked
  by measurement (see *Thirty tantos*).
- **Juegos.** It is the chance of the current juego. Matches of 3 or 5
  juegos are out of scope (#142).
- `a` and `m` are parameters with the fitted values as defaults only so the
  refit tool and the calibration test evaluate candidate constants with the
  same code; bots call it without them.

## Measuring and refitting

`lib/bots/match_chance_fit.dart`, next to the arena it builds on, and a thin
CLI in `tool/match_chance.dart`, as `lib/bots/arena.dart` and
`tool/arena.dart` are split:

- **`measureScores({matches, seed, rules, bot})`** plays seeded mirror
  matches (one bot factory in all four seats, `StrategicBot(calculador)` by
  default) to one juego and returns a `ScoreTable`: for every deal and each
  pair, the cell `(us, them, mano)` with how many deals and how many of them
  that pair went on to win. It reuses the arena's match loop (`_play` in
  `lib/bots/arena.dart`), refactored if needed so its hook sees the
  `MatchState` at each hand (score and mano at the deal); arena results stay
  identical.
- **`fitMatchChance(table)`** fits `a` and `m` by maximum likelihood. With
  `x₁ = (needThem − needUs)/√(needUs + needThem)` and `x₂ = s/√(…)` the
  model is a logistic regression with two features and no intercept, so
  Newton–Raphson on the 2×2 system converges in a few steps; no grid search
  and no Python. It returns `a`, `m` and their standard errors from the
  inverse Fisher information (naive: deals of one match are correlated, so
  they are somewhat optimistic, as the research says).
- **`calibration(table, {a, m})`** groups cells by predicted chance into ten
  bins of width 0.1 (as the research's table) and returns, per bin, the
  deals, the mean predicted and the observed rate.
- **`tool/match_chance.dart [target] [matches] [seed]`**, defaults `40 2500
  1`, prints Markdown: the fitted `a` and `m` with their errors next to the
  constants in the code, the calibration by decile of both, the hands per
  match of the sample, and a few cells (0–0, 35–25, 35–30, 37–37 as mano and
  postre). It splits the matches across `Platform.numberOfProcessors`
  isolates (`Isolate.run`, seeds by chunk, results merged) so 20,000 matches
  take minutes, not the ~20 a single isolate needs (~65 ms a match measured).
- **When to refit**: whenever a change moves the bots' style (M6 will:
  fewer órdagos lengthen matches and move the curve). The PR that changes
  the bots runs the tool with 20,000 matches, updates `matchChanceA` and
  `matchChanceM` if the calibration test fails or the fit moves beyond its
  interval, and records it in the roadmap.

## Thirty tantos

Result (20,000 matches each, seeds 1–20,000): at 40, a = 0.755
(0.749–0.762), m = 0.116 (0.068–0.164); at 30, a = 0.784 (0.775–0.792),
m = 0.138 (0.089–0.188), with 5.9 hands per match against 8.0. The 40
constants miss decile 1 at 30 beyond the tolerance, so each target has its
own pair.

The mano of the first hand is the one dealt to: in mus corrido whoever cuts
becomes mano (R-MUS-5), and counting that mano, who cut on good cards,
inflated m to 0.25.

Before merging, the tool runs 20,000 matches at a target of 30. Criterion:
if the 40 constants calibrate the 30 table within the same tolerance as the
drift test applies at that size, one pair of constants serves both targets.
Otherwise the constants become one pair per target (a `switch` on `target`
in the function's defaults) and the test checks both. The result and the
numbers go in the PR and in the roadmap decision.

## Tests

`test/bots/match_chance_test.dart`, all from explicit scores, no sampling:

- Edges: 1 at `us == target` and beyond, 0 at `them == target` and beyond,
  both targets, both values of `mano`.
- Strictly between 0 and 1 over the whole grid short of the target.
- Symmetry, exhaustively over `0..target+5` × `0..target+5` (both pairs not
  past the target), both targets, both `mano`.
- Monotonicity in `us` and in `them`, exhaustively over the same grids; mano
  never worse than postre.
- Table values: 0–0 → 0.50 ± 0.01 (as mano and postre: 0.5 ± the mano
  term); 35–25 → 0.85 ± 0.03; 35–30 → 0.74 ± 0.03; 5–0 → 0.60 ± 0.03;
  both at 37, mano → above 0.5.
- The research's checks against the old `_continuing` are not reproduced:
  `_continuing` is #131's.

`test/bots/match_chance_fit_test.dart`:

- **The fit recovers known constants**: a `ScoreTable` drawn with a seeded
  `Random` from the model with `a = 0.6, m = 0.2` (and with the shipped
  constants) is fitted back within 3 standard errors. Fast: no matches.
- **Calibration** of a hand-built table: bins, counts and means as computed
  by hand; empty bins are left out.
- **`measureScores`** counts each deal once per pair (the two pairs' deals
  are equal, their wins add up to the deals) and is deterministic for a seed.
- **The fit has not drifted** (the issue's done criterion): a seeded sample
  of `MATCH_CHANCE_MATCHES` matches (default 200, ≈ 1,600 deals) of the
  current bots, calibrated with the shipped constants; every decile with
  enough deals must have `|observed − predicted| ≤ 3·√(2·p(1−p)/n)`, where
  `n` is the bin's deals and the factor 2 is a design effect for the
  correlation of deals within a match. The tolerance shrinks with the
  sample, so `MATCH_CHANCE_MATCHES=20000 flutter test
  test/bots/match_chance_fit_test.dart` is a strict check, as
  `SIMULATION_MATCHES` is for the simulation.
- **Speed**: as built it runs for each target, 200 matches each, seeds
  from 100,001 (outside the fitted sample). Under `flutter test` that is
  ~90 s at 40 and ~70 s at 30 on its own, but it runs beside
  `strategic_bot_test.dart` (3:20): the whole suite went from 195 to 201 s.

## Commands

```bash
flutter test test/bots/match_chance_test.dart test/bots/match_chance_fit_test.dart
MATCH_CHANCE_MATCHES=20000 flutter test test/bots/match_chance_fit_test.dart
dart run tool/match_chance.dart 40 20000 1    # refit at 40
dart run tool/match_chance.dart 30 20000 1    # check at 30
tool/ci.sh
```

## Boundaries

- **Always**: the function stays pure (no clock, no unseeded randomness);
  sampling takes seeds; numbers in the PR come with n and intervals.
- **Never**: change a bot decision, `_continuing` or the answer/open logic of
  `strategic_bot.dart` (#129 is editing it in parallel; replacing
  `_continuing` is #131); add a Python or other new dependency.
- **Out of scope**: #129 (which also adds hands per match to the arena
  report), #131–#142.
- `docs/ROADMAP.md` gets a decision and the tool under *Where things live* in
  the same PR. #129 adds a decision too: whoever merges second rebases.

## Success criteria

- `matchChance` meets every property above, tested.
- The drift test passes at the default sample and at 20,000 matches.
- The tool refits `a` and `m` at 40 within the research's values (0.781 and
  0.090, within their errors) and reports the check at 30.
- `tool/ci.sh` green; no arena or bot test changes its numbers.

## Assumptions

1. `mano` means the mano of the hand dealt at that score; computing it for a
   score after the current hand is the caller's job (#131).
2. Both pairs at or past the target, or negative scores, are asserted, not
   handled.
3. Hands per match lands in the arena with #129 (the issue says so), not
   here; the refit tool prints it for its own sample only because it has it.
4. The fitting and measuring code lives in `lib/bots/` like the arena, so it
   is tested like the rest of `lib/`; the tool is a thin CLI.
5. A design effect of 2 for the drift tolerance; checked once while building
   by comparing the spread of decile errors across seeds, and changed (here
   and in the test) if it is clearly off.
6. One pair of constants for both targets unless the 30 measurement says
   otherwise (criterion above).
7. The model is the current bots' (`StrategicBot(calculador)` mirror
   matches); other personalities share the constants.

## Open questions

None blocking. The 30-tanto result may turn assumption 6 into constants per
target; that is decided by the measurement, not by the owner.
