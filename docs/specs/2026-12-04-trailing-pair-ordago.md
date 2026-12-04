Status: implemented

# The trailing pair órdagos in desperation (#133)

## Objective

Near the end of a match, a pair far behind against rivals about to go out
should stake the match on an órdago instead of small envites, which only
feed the rivals (mustembleque id=19, casino.es, maratonesdemus; research
note §3.1). Today `StrategicBot.opensWithOrdago`
(`lib/bots/strategic_bot.dart`) treats every pair that doesn't lead
(`matchChance` < `leaderAt`) alike:

```dart
final nearTheEnd = max(us, them) >= target - 10;
final continuing = (0.5 + (us - them) / target).clamp(0.05, 0.95);
return (nearTheEnd && chance >= 0.95 - boldness * 0.15) ||
    (continuing < 0.15 && chance >= 0.6);
```

`continuing` is the linear line #131 removed from the answers, still alive
here. Measured on `master` (`56872b2`), 20,000 mirror matches of
`StrategicBot(calculador)` to 40, seeds 0–19,999, with some pair within 10
of the target, a pair 5–14 behind opens a lance with an envite 21.0 %
(20.7–21.4) and with an órdago 16.6 % (16.3–16.9), much as a level pair
(23.1 % and 16.5 %). Only 15 or more behind does it switch (2.1 % and
36.0 %).

The owner finds matches of ~8.1 hands far too short and wants the trailing
pair to órdago more near the end, as people do. **The rule must not make
matches shorter.**

## The rule

Let `W = matchChance(us, them, target, mano: nextMano)`, as #132 computes
it in `opensWithOrdago` (the score from `SeatView.score`, the mano of the
next hand). Opening a lance with read `chance` and boldness `b`:

- **Leader, `W ≥ leaderAt` (0.7)**: unchanged (#132).
- **Trailing, `W < trailingAt` (0.3) and `them ≥ target − 10`** (the rivals
  can go out soon): órdago if
  `chance ≥ W + trailingMargin − 0.15·b`, with `trailingMargin = 0.2`, or
  if today's near-the-end bar holds (`chance ≥ 0.95 − 0.15·b`).
- **Everyone else**: órdago only near the end with today's bar
  (`max(us, them) ≥ target − 10` and `chance ≥ 0.95 − 0.15·b`).
- The `continuing < 0.15 && chance ≥ 0.6` clause is **removed**: with the
  rivals more than 10 away nobody órdagos in desperation (it fired in
  1.2 % of the openings with both pairs below 30, for 1.9 % of matches).
- If the órdago doesn't fire, `_open` goes on as today (envite, bluff or
  paso). `_answer` is untouched: the rivals answer the trailing órdago
  with #131's `nextHandChance` rule.

`trailingAt` and `trailingMargin` are named statics with a doc comment,
like `leaderAt`. The bar is a pure function: `trailingOrdagoBar(W, b)`.
Personalities stay numbers: at the same W, El Prudente needs W + 0.17, El
Calculador W + 0.125, El Farolero W + 0.095, La Temeraria W + 0.065.

Bars at 40 (W with the next hand's mano ours / not ours; constants of
`master`, a 0.840, m 0.129):

| Score | W | Calculador's bar | Today (Calculador) |
|---|---|---|---|
| 15–35 | 0.045 / 0.043 | 0.17 | 0.6 (`continuing` 0.05) |
| 25–35 | 0.136 / 0.129 | 0.26 | 0.875 |
| 30–35 | 0.259 / 0.246 | 0.38 | 0.875 |
| 35–38 | 0.288 / 0.269 | 0.41 | 0.875 |
| 25–30 | 0.307 / 0.296 | 0.875 / 0.42 | 0.875 |
| 30–30 | 0.507 / 0.493 | 0.875 | 0.875 |
| 20–25 | below target − 10 | never | never |

At 30: 5–25 gives W 0.046, 20–25 0.26, 20–20 0.51.

## Measurements (prototype, not committed)

All through the runner (`just arena strategic ref@master 10000`, `just
mirror strategic --matches 20000`), 20,000 matches each, to 40, El
Calculador, the same deals for every variant. Win rates against
`ref@master` with the 95 % interval from the 10,000 duplicate pairs (#151).
The mirror's opening counts come from an extension of `MirrorTally`
(openings, envites and órdagos by `LeadBand`, and the band of whoever
threw the órdago that ended the match), part of this change.

| Variant | vs `ref@master` | Hands (arena / mirror) | Ended by an órdago (mirror) | Opening órdago at −14…−5 / ≤ −15 |
|---|---|---|---|---|
| `master` | — | — / 8.11 | 45.1 % | 16.6 % / 36.0 % |
| A: the issue's rule (margin 0.3), at any score | 51.6 % (51.2–51.9) | 7.81 / 7.52 | 65.4 % | 54.8 % / 68.2 % |
| B: margin 0.3, rivals ≥ target − 10 | 50.8 % (50.6–51.0) | 8.15 / 8.20 | 52.4 % | 54.9 % / 68.8 % |
| C: B keeping the `continuing` clause | 50.9 % (50.7–51.1) | 8.14 / 8.17 | 53.8 % | 55.0 % / 68.6 % |
| D: B with margin 0.4 | 50.4 % (50.2–50.6) | 8.14 / 8.18 | 49.9 % | 44.9 % / 55.9 % |
| **E: B with margin 0.2 (proposed)** | **51.2 % (51.0–51.5)** | **8.17 / 8.23** | **55.6 %** | **67.0 % / 82.3 %** |
| F: B with margin 0.1 | 51.8 % (51.5–52.0) | 8.18 / 8.24 | 58.9 % | 80.3 % / 95.0 % |

Mirror of E, by the lead of the pair that acts (some pair within 10 of the
target):

| Lead | Opens with envite (today) | Opens with órdago (today) | Accepts an órdago it is thrown (today) | Matches ended by an órdago it threw (today) |
|---|---|---|---|---|
| ≤ −15 | 1.0 % (2.1 %) | 82.3 % (36.0 %) | 68.9 % (70.8 %) | 3.0 % (1.4 %) |
| −14…−5 | 1.7 % (21.0 %) | 67.0 % (16.6 %) | 52.7 % (55.6 %) | 12.9 % (2.9 %) |
| −4…4 | 22.0 % (23.1 %) | 19.2 % (16.5 %) | 21.3 % (22.8 %) | 17.1 % (13.8 %) |
| 5…14 | 30.5 % (29.4 %) | 14.4 % (11.9 %) | 4.8 % (4.0 %) | 19.7 % (21.8 %) |
| ≥ 15 | 45.3 % (41.3 %) | 3.6 % (2.4 %) | 1.6 % (1.3 %) | 2.9 % (3.4 %) |
| both below target − 10 | 37.7 % (36.5 %) | 0.0 % (1.2 %) | — (2.4 %) | 0.0 % (1.9 %) |

**Why matches get longer, not shorter.** The leader refuses almost every
trailing órdago (#131: it answers on `nextHandChance`, and at 35–25 that
is about 0.85), so a refused órdago pays the trailing pair a tanto per
lance and it climbs back instead of feeding the leader with envites it
can't win. More matches end in an accepted órdago (55.6 % against
45.1 %), fewer in the count, and they last a little longer.

**Interaction with #131 and #132**: the rivals' acceptance by lead barely
moves (above); the leader's own órdagos (5…14, ≥ 15) rise slightly
(14.4 % against 11.9 % of openings at 5…14) because the rule makes the
trailing pair climb into bands where W < 0.7 for the leader more often;
#132's bar itself is unchanged.

**Discarded**:

- **A** (the issue's rule as written): it also fires with the rivals far
  from the target (W < 0.3 at 0–15), 2.47 órdagos per match with both
  pairs below 30 against 0.45, and matches drop to 7.52 hands with 65 %
  ending in an órdago. It wins most against today's bot, by exploiting a
  rival who refuses, and makes matches shorter: against the owner's ask.
- **C**: the same as B within the intervals; keeping the linear
  `continuing` clause adds a second, inconsistent notion of «behind».
- **D** (0.4): wins less than E and órdagos less near the end.
- **F** (0.1): wins a little more than E (+0.6 points), but the trailing
  pair órdagos on 95 % of its openings at ≤ −15 and 80 % at −14…−5,
  whatever its cards and whatever its personality (La Temeraria's bar
  would be below W): it stops reading the hand at all.

**`just bot-issue` on E** (against `ref@master`, 20,000 matches each):

| Run | E | `ref@master` |
|---|---|---|
| Arena to 40, E vs ref | 51.2 % (51.0–51.5), 8.17 hands | — |
| Arena to 30, E vs ref | 51.1 % (50.9–51.3), 5.99 hands | — |
| Against `HeuristicBot`, same deals | 65.8 % (65.2–66.5), 8.05 hands | 64.7 % (64.1–65.3), 8.01 hands |
| Mirror to 40 | 8.23 hands; count 44.4 %, órdago 55.6 % | 8.11 hands; count 54.9 %, órdago 45.1 % |

`flutter test test/bots/strategic_bot_test.dart` passes with E, the
personality orderings and «each beats `RandomBot`» included. The decisions
pin moves in all 12 of its cases (every personality and rule set).

**`matchChance` drifts far.** With E in four seats, the strict drift check
fails at deciles 0–3 and 6–9 for both targets (on `master` only 0 and 9):
the pair behind wins more than the curve says (decile 0: predicted 0.062,
observed 0.083 at 40). Refitted on 20,000 matches: 40, a 0.748
(0.742–0.755), m 0.144 (0.098–0.191), against 0.840 and 0.129 today; 30, a
0.740 (0.731–0.748), m 0.169 (0.122–0.217), against 0.838 and 0.143. The
refitted curves calibrate within 0.004 in every decile but 0 (40: 0.067
against 0.065; 30: 0.071 against 0.063). A smaller `a` is what the owner
asked for in numbers: a lead is worth less, comebacks happen.

The refit feeds back into the rule: W is flatter, so the trailing pair's W
rises (25–35: 0.136 → about 0.16) and its bar with it, and the leader's W
falls (35–25: 0.87 → 0.85), so #132's bar binds a little less. The
implementation refits, then measures again on the refitted constants
(arena against `ref@master`, against `HeuristicBot`, mirror), and refits
once more if the drift check still fails beyond deciles 0 and 9. The
numbers above are before that refit; they will move a little.

## Canonical decisions (unit tests)

In `test/bots/strategic_bot_test.dart`, with the file's helpers, as #132's
tests (seat 0 postre, opening grande after three pasos, `_choices` over
seeds 0–4):

1. **Desperate órdago**: a grande read near 0.5 (pick a hand measured at
   0.45–0.55 over 20,000 samples, e.g. `R C 7 4`), at 15–35 to 40 → every
   choice is an órdago. Today: none (`continuing` 0.05 but read < 0.6).
2. **Not at level**: the same hand at 30–30 → no choice is an órdago.
3. **Not with the rivals far**: the same hand at 0–25 (W ≈ 0.1, rivals
   below target − 10) → no órdago.
4. **Both targets**: 1 and 2 at 5–25 and 20–20 to 30.
5. **`trailingOrdagoBar`**, exact: W 0.1, b 0.5 → 0.225; b 0.2 → 0.27;
   b 0.9 → 0.165; non-decreasing in W, non-increasing in boldness.
6. **`opensWithOrdago`**, exact boundaries: at 30–35 (W from
   `matchChance`), b 0.5, 0.005 under the bar → no, 0.005 over → órdago;
   at 25–29 (rivals at target − 11), chance 0.8 → no; 15–38 chance 0.88 →
   órdago (as today); the leader's cases of #132 unchanged.

Existing tests stay green; #132's test «25–35 and 15–38, chance 0.88 →
órdago» keeps holding. Any test pinned on the `continuing` clause (an
órdago with both pairs below target − 10) changes with it, named in the PR.

## What must not regress

- **Against the previous bot**: ≥ `ref@master` on the same deals, 20,000
  matches (`just arena strategic ref@master`): the interval's lower bound
  at or above 50 %.
- **Against `HeuristicBot`**: not below `ref@master` on the same deals.
- **Hands per match**: not below `ref@master`'s (mirror and arena).
- **Personalities**: the orderings in `strategic_bot_test.dart` and each
  personality beating `RandomBot`.
- **`matchChance` drift**: it drifts (above). Refit with `just refit 40`
  and `just refit 30`, update `matchChanceConstants` in the same PR, then
  `just drift`: deciles 1–8 must pass; 0 and 9 already fail on `master`
  (known, out of scope). Every other measurement is taken after the refit.
- **Simulation**: `just simulate`.

**Decisions pin**: `test/bots/decisions_pin_test.dart` moves (the trailing
pair órdagos where it said envite or paso, and órdagos with both pairs
below target − 10 disappear); its expected moves are re-recorded in the
same PR, as a bot change. `results_pin_test.dart` moves only if a pinned
measurement plays `StrategicBot`; re-recorded likewise.

## Commands

```bash
flutter test test/bots/strategic_bot_test.dart
just arena strategic ref@master
just arena strategic heuristic
just mirror strategic
just bot-issue           # everything above, against master, cached
just drift
just simulate
tool/ci.sh
tool/ci.sh all           # on the pushed head, for local-e2e
```

## Project structure

- `lib/bots/strategic_bot.dart`: `trailingAt`, `trailingMargin`,
  `trailingOrdagoBar`, the new branch of `opensWithOrdago`.
- `lib/bots/mirror.dart`, `tool/eval/report.dart`: openings by band and
  who ended the match, in the mirror report.
- Tests in `test/bots/strategic_bot_test.dart`, `test/bots/mirror_test.dart`
  (if it exists; otherwise the mirror's tests where they live), the pins.
- `docs/ROADMAP.md`: the decision with these measurements.

## Code style

As #132: named statics with doc comments, a pure static bar, no logic by
personality name, no comments beyond doc comments.

```dart
static double trailingOrdagoBar(double matchChance, double boldness) =>
    matchChance + trailingMargin - 0.15 * boldness;
```

## Boundaries

- **Always**: every number with n and an interval, through the runner; one
  commit per task; the roadmap in the same PR.
- **Ask first**: changing `trailingMargin`, `trailingAt` or the «rivals
  within 10» condition from what the owner approves here; anything that
  makes matches shorter than `ref@master`'s.
- **Never**: touch `_answer`, the leader's branch (#132), the mus cut, or
  `HeuristicBot`; add a dependency; throwaway runners.

## Success criteria

- The canonical decisions green; `tool/ci.sh` green.
- ≥ `ref@master` on the same deals over 20,000 matches; not worse against
  `HeuristicBot`; hands per match not below `ref@master`'s; personality
  orderings kept; drift (bar the known tails) and simulation green.

## Assumptions

1. «Near the end» for the trailing rule is the rivals within 10 of the
   target, the same 10 as `nearTheEnd` and the mirror's bands.
2. `trailingAt = 0.3` from the issue; not varied here (the margin moves
   behaviour far more).
3. Only El Calculador was measured head to head; the other personalities
   are covered by the orderings test.
4. Matches of 3 or 5 juegos use the current juego's score (#142).

## Result

Measured by `just bot-issue` against `ref@master` (`56872b2`) after the
refit, 20,000 matches per run, the same seeds as above.

- **`matchChance` refitted once and stable.** First refit on the new
  bot: 40, a 0.748 (0.742–0.755), m 0.144 (0.098–0.191); 30, a 0.740
  (0.731–0.748), m 0.169 (0.122–0.217). Refitted again with those
  constants in the bot: 40, a 0.746 (0.739–0.753), m 0.138 (0.091–0.184);
  30, a 0.742 (0.733–0.750), m 0.155 (0.107–0.203), within the intervals,
  so the first refit is kept. The strict drift check **passes at every
  decile, to 40 and to 30**, deciles 0 and 9 included, which fail on
  `master` (40, decile 0: predicted 0.067, observed 0.066, tolerance
  0.010; decile 9: 0.933 and 0.934).
- **Against the previous bot**, same deals: to 40, 50.9 % (50.7–51.1),
  8.15 hands; to 30, 50.9 % (50.6–51.1), 5.98 hands.
- **Against `HeuristicBot`**: 65.6 % (65.0–66.2), 8.05 hands; the
  previous bot 64.7 % (64.1–65.3), 8.01 hands.
- **Mirror matches**: 8.18 hands against 8.11; ended by the count 41.8 %
  against 54.9 %, by an accepted órdago 58.2 % against 45.1 %, by a «no
  quiero» 0.0 % both.
- **Openings with some pair within 10 of the target** (envite / órdago):
  ≤ −15, 1.1 % / 80.0 % (2.1 % / 36.0 %); −14…−5, 2.6 % / 62.3 %
  (21.0 % / 16.6 %); −4…4, 22.6 % / 17.9 % (23.1 % / 16.5 %); 5…14,
  28.2 % / 15.9 % (29.4 % / 11.9 %); ≥ 15, 42.4 % / 5.8 % (41.3 % /
  2.4 %). Both below target − 10: 0.0 % órdagos (1.2 %).
- **Acceptance of órdagos** by the answering pair's lead: 5…14, 5.4 %
  (4.0 %); ≥ 15, 2.0 % (1.3 %); −14…−5, 49.1 % (55.6 %). The leader's
  órdagos rise a little (5…14 opens with one 15.9 % against 11.9 %): with
  the flatter curve, W ≥ 0.7 needs a larger lead, so #132's bar applies
  at fewer scores.
- **Tests**: the canonical decisions above; the personality orderings and
  «each beats `RandomBot`» pass; the decisions pin and the results pin
  re-recorded (all 12 pinned decisions and both pinned measurements move).
- **Deviations**: the mirror's openings table reports the band of whoever
  threw the órdago that ended a match per band, not per W. Test 3 at 30
  uses 0–15 as the early score.

## Decisions of the owner (2026-12-04)

1. **Margin 0.2**, not 0.1.
2. **More matches ending in an accepted órdago is fine** (55.6 % against
   45.1 %), as long as they don't get shorter.
3. **`matchChance` is refitted in this issue**, documented in full: the
   constants before and after with their intervals, the drift check before
   and after, and every measurement of this spec repeated on the refitted
   constants, in the PR and in `docs/ROADMAP.md`.

4. **The early desperate órdago goes**: the `continuing < 0.15` clause is
   removed, so nobody órdagos in desperation with both pairs below
   target − 10; far behind early, the pair comes back with envites.

## Open questions for the owner

None.
