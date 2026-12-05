Status: implemented

# A credible órdago says what the thrower holds (#135)

## Objective

#135 says the bot refuses almost every órdago at level scores and that a
bot throwing an órdago whenever its lance read is ≥ 0.72 beats it 60.9 %.
Those numbers predate #131, #132, #133, #147 and #151. Re-measured on
`master` (`be8051c`), **the bot is still exploitable, but the other way
round: it accepts too many órdagos that come with a strong hand, not too
few.** Answering an órdago, `_answer` reads the lance as if the thrower's
hand were random: an envite lowers the read by `betSignal`, an órdago by
nothing. Against an órdago from a pair that has something to lose, that
read is far too high.

The goal: a bot that answers an órdago on what the órdago tells, so that
no órdago policy beats it, without making matches shorter (the owner
finds ~8 hands far too short).

## Evidence on `master`

All through the runner, El Calculador, to 40, seeds from 0; win rates with
the 95 % interval from the 10,000 duplicate pairs (#151), mirror numbers
over 20,000 matches with Wilson intervals. The acceptance-by-thrower and
calibration figures come from a prototype probe in `MirrorTally` (the lance
read when answering, and whether the answering pair held the best hand for
that lance at the end of the hand); not part of this change.

### Who throws, who accepts, who wins the lance

The thrower's situation, as `opensWithOrdago` sees it: **desperate**
(`matchChance` < `trailingAt` and the answering pair within 10 of the
target, #133), **leader** (`matchChance` ≥ `leaderAt`, #132), **near**
(anyone else with some pair within 10). Nobody órdagos with both pairs
further away.

| Thrower | Answers | Accepted | Answering pair wins the lance |
|---|---|---|---|
| desperate | 85,492 | 4.2 % (4.0–4.3) | 28.3 % (28.0–28.6) |
| leader | 9,722 | 53.3 % (52.3–54.3) | 3.2 % (2.8–3.5) |
| near | 13,678 | 21.2 % (20.6–21.9) | 3.0 % (2.8–3.4) |

By lance, against a leader: grande 49.0 % accepted (3.6 % won), chica
47.2 % (2.9 %), pares 62.0 % (4.7 %), juego 75.2 % (0.0 %), punto 58.1 %
(2.5 %). By the answering pair's lead: −14…−5 accepts 49.1 % and wins the
lance 3.3 %; ≤ −15 accepts 69.4 % and wins 1.7 %.

### Calibration of the read when an órdago is on the table

How often the answering pair wins the lance, by its read:

| Read | Against a leader | Against a near pair | Against a desperate pair |
|---|---|---|---|
| 0.3–0.4 | 0.1 % | 0.1 % | 21.6 % |
| 0.5–0.6 | 0.3 % | 0.5 % | 37.4 % |
| 0.7–0.8 | 6.1 % | 12.6 % | 65.9 % |
| 0.8–0.9 | 23.2 % | 27.2 % | 76.4 % |
| 0.9–1.0 | 52.7 % | 59.7 % | 90.0 % |

Against a desperate pair the read is calibrated within a few points (its
órdago says little: #133 throws it on a read of `matchChance` + 0.2 −
0.15·b, about 0.2–0.4). Against a pair with something to lose it is
worthless below 0.7: those órdagos come with a lance read of 0.875 or more.

### Exploit bots against today's bot

A copy of `StrategicBot` that opens a lance with an órdago on its own rule
and otherwise plays as `StrategicBot`, against `strategic` on `master`,
20,000 matches each:

| Exploit | Wins | Hands per match |
|---|---|---|
| Órdago at every opening | 29.5 % (28.9–30.1) | 1.62 |
| Órdago at every opening with the lead within ±4 | 32.3 % (31.7–32.9) | 2.55 |
| The same, only with some pair within 10 of the target | 45.4 % (45.1–45.7) | 8.04 |
| Órdago with a lance read ≥ 0.6, any score | **59.6 % (59.0–60.2)** | 3.61 |
| ≥ 0.72 (the issue's) | **62.9 % (62.3–63.5)** | 4.12 |
| ≥ 0.8 | **63.4 % (62.8–64.0)** | 4.46 |
| ≥ 0.9 | **62.4 % (61.8–62.9)** | 5.71 |
| #133's rule with margin 0.1 | 50.4 % (50.2–50.6) | 8.19 |
| … margin 0.0 | 50.7 % (50.5–50.9) | 8.19 |
| … margin −0.1 | 50.9 % (50.7–51.1) | 8.19 |

Bluffed órdagos lose: #131 made the bot call them. Órdagos with a good hand,
thrown from 0–0 on, win by 12–13 points: the bot calls with a read of 0.5
or 0.6, which against such a hand wins the lance a few times in a hundred.
A person who learns that «the bot calls órdagos» exploits it the same way.
The trailing variants are #133's margin, not this issue (below).

## The rule

Answering an órdago (`envite.ordago`), the read becomes

```
credibleRead = desperate ? read : max(0, read − ordagoSignal)
```

with `ordagoSignal = 0.3`, and `desperate` true when the thrower's pair is
in #133's desperation: its `matchChance` (the score from its side, with
the next hand's mano) below `trailingAt`, and the answering pair within 10
of the target. Everything else is today's rule: `_ourNoQuieroLoses` still
forces quiero; accept when `credibleRead > nextHandChance(view, give:
noQuieroPoints) + (partnerAnswers ? clearOrdago : 0)`.

- `read` is today's: the lance chance minus `betSignal` per rival envite in
  the lance, `raiseSignal`, `partnerSignal`. The órdago itself still adds
  no `betSignal`; `ordagoSignal` replaces it.
- `ordagoSignal` is a named static with a doc comment, like `betSignal`.
  `inDesperation(us:, them:, target:, nextMano:)` is a pure static:
  `opensWithOrdago` asks it from the opener's side, `_answer` from the
  thrower's, and the unit tests check it.
- Boldness does not enter, as in #131. Personalities stay numbers.
- Opening is untouched: the bots throw the same órdagos as today.

## Measurements (prototype, not committed)

Same seeds as above. `cred s` is the rule with `ordagoSignal = s`.

### Against the previous bot and `HeuristicBot`

| Variant | vs `ref@master` | Hands (arena) | vs `HeuristicBot` |
|---|---|---|---|
| `master` | — | 8.19 | 65.6 % (65.0–66.2) |
| cred 0.2 | 51.4 % (51.3–51.6) | 8.25 | |
| **cred 0.3 (proposed)** | **51.9 % (51.7–52.1)**; to 30, 52.5 % (52.3–52.7), 6.10 hands | **8.28** | **65.6 % (65.0–66.2)** |
| cred 0.4 | 52.1 % (51.9–52.3) | 8.29 | 65.6 % (65.0–66.2) |
| cred 0.5 | 52.2 % (52.0–52.4) | 8.31 | |
| cred 0.6 | 52.1 % (51.9–52.4) | 8.32 | |
| all 0.3 (desperate órdagos discounted too) | 51.5 % (51.2–51.8) | 8.38 | |

### The exploits against the fixed bot

Each exploit plays on top of the fixed bot (its own answers fixed too):

| Exploit | vs `master` | vs cred 0.3 | vs cred 0.4 |
|---|---|---|---|
| Every opening | 29.5 % | 16.2 % (15.7–16.8) | 16.7 % (16.2–17.2) |
| Lead within ±4 | 32.3 % | 34.0 % (33.4–34.5) | 44.3 % (43.7–44.9) |
| Lead within ±4, near the end | 45.4 % | 48.3 % (48.0–48.6) | **50.5 % (50.2–50.9)** |
| Read ≥ 0.6 | 59.6 % | 40.5 % (39.9–41.1) | 40.4 % (39.8–41.0) |
| Read ≥ 0.72 | 62.9 % | 43.5 % (43.0–44.1) | 42.5 % (42.0–43.1) |
| Read ≥ 0.8 | 63.4 % | 45.3 % (44.8–45.9) | 44.1 % (43.6–44.7) |
| Read ≥ 0.9 | 62.4 % | 49.5 % (49.0–50.0) | 47.8 % (47.3–48.3) |
| #133 with margin 0.0 | 50.7 % | 50.6 % (50.4–50.9) | 50.7 % (50.5–51.0) |
| #133 with margin −0.1 | 50.9 % | 50.8 % (50.6–51.1) | 50.8 % (50.6–51.1) |

With 0.3 no exploit wins beyond #133's own margin question. With 0.4 a
level pair bluffing órdagos near the end starts to win (50.5 %): the
discount is then large enough to fold good hands. 0.3 is the balance.

### Mirror matches

| | `master` | cred 0.3 | cred 0.4 |
|---|---|---|---|
| Hands per match | 8.18 | **8.37** | 8.41 |
| Ended by the count | 41.8 % | 57.9 % | 61.9 % |
| Ended by an accepted órdago | 58.2 % | 42.1 % | 38.1 % |

Acceptance by the answering pair's lead (some pair within 10), `master` →
cred 0.3: ≤ −15, 69.4 % → 28.8 % (26.7–31.0); −14…−5, 49.1 % → 20.5 %
(19.7–21.2); −4…4, 21.4 % → 9.8 % (9.4–10.2); 5…14, 5.4 % → 5.3 %; ≥ 15,
2.0 % → 2.1 %. By thrower: leader 53.3 % → 23.0 %, near 21.2 % → 8.0 %,
desperate 4.2 % → 4.3 %. With the discount, the read against a leader
wins 48 % of the lances at 0.6–0.7 and 84 % at 0.7–0.8: close to
calibrated where it decides.

Openings by band barely move (the opening rules are untouched): −14…−5
opens with an órdago 62.9 % (62.3 % today), ≤ −15 80.1 % (80.0 %).

**Why matches get longer.** The trailing pair stops calling the leader's
órdagos with hands that lose them, so it keeps playing hands instead of
losing the match on one lance: 16 points more matches reach the count.

### #133's margin on top of the fix

`trailingMargin` 0.1, 0.2 (today), 0.3, with cred 0.3:

| Margin | vs `ref@master` | vs cred 0.3 with 0.2 | Mirror hands | Ended by an órdago | Órdago at −14…−5 / ≤ −15 |
|---|---|---|---|---|---|
| 0.1 | 52.4 % (52.1–52.6) | 50.4 % (50.2–50.5) | 8.37 | 46.8 % | 75.2 % / 93.4 % |
| **0.2** | 51.9 % (51.7–52.1) | — | 8.37 | 42.1 % | 62.9 % / 80.1 % |
| 0.3 | 51.4 % (51.2–51.7) | 49.5 % (49.4–49.7) | 8.35 | 37.7 % | 51.7 % / 66.6 % |

The same picture as in #133: 0.1 wins 0.4 points more and órdagos on 93 %
of its openings at ≤ −15, whatever the cards. The fix doesn't move the
answer to desperate órdagos, so it doesn't move the reason the owner chose
0.2. **Proposal: keep 0.2.** With 0.1, against `HeuristicBot` 65.9 %
(65.3–66.5).

### Discarded

- **cred 0.4–0.6**: 0.2–0.3 points more against `ref@master`, within
  noise of each other, but the near-the-end level bluff wins 50.5 % at
  0.4, and acceptance drops further (matches 8.41 hands, 62 % to the
  count). Not worth an exploitable hole.
- **cred 0.2**: wins less (51.4 %) and leaves the ≥ 0.72 exploit at
  47.7 %, close to even.
- **all 0.3** (discounting desperate órdagos too): 51.5 %, less than cred
  0.3; the read against a desperate thrower is already calibrated.
- **Dealing the thrower a hand worth its órdago** in `Knowledge` (as the
  cutter's hand): more principled, but needs a strength percentile table
  per lance and a bar per situation, and the flat discount already closes
  every exploit tried. Left for later if a stronger thrower appears.
- **The issue's direction (accept more at level scores)**: refuted;
  accepting more is what the value exploits feed on.

## Canonical decisions (unit tests)

In `test/bots/strategic_bot_test.dart`, with the file's helpers (seat 0
answering, `_choices` over seeds 0–4):

1. **A credible órdago is refused with a middling hand**: at 0–0 to 40, a
   rival who didn't cut opens the grande with an órdago, the answerer
   holds a hand read at 0.55–0.7 (e.g. `R R C 7`, pick one measured over
   20,000 samples), partner already answered → every choice is no quiero.
   Today: quiero.
2. **Still called with a strong one**: the same with a hand read ≥ 0.9
   (e.g. `R R R C`) → quiero.
3. **A desperate órdago is answered as today**: 35–15 (the thrower at 15,
   `matchChance` < 0.3, the answerer within 10), the same grande with a
   read where today accepts → quiero, as today.
4. **The forced quiero stays**: a no quiero that takes the rivals to the
   target is never said, whatever the read.
5. **`inDesperation`**, exact: 15–35 yes; 30–30 no; 0–25 no (the
   answerer far from the target); at 30 the matching scores.

## What must not regress

- **Against the previous bot**: ≥ `ref@master`, 20,000 matches, lower
  bound ≥ 50 %, to 40 and to 30.
- **Against `HeuristicBot`**: not below `ref@master` on the same deals.
- **Hands per match**: not below `ref@master`'s (arena and mirror).
- **Exploits**: none of the exploit variants above above 50 % against the
  new bot (except #133's margin variants, a style choice). They stay
  prototypes, re-measured in the PR from the prototype diff.
- **Personalities**: the orderings in `strategic_bot_test.dart` and each
  beating `RandomBot`.
- **`matchChance` drift**: matches change shape (16 points more end in
  the count), so the curve is likely to move. `just drift`; if it fails,
  refit with `just refit 40` and `just refit 30`, update the constants in
  the same PR and measure everything again on them, as #133 did.
- **Simulation**: `just simulate`.

**Pins**: `decisions_pin_test.dart` moves (every pinned match where a
credible órdago was accepted with a read below the bar); re-recorded in
the same PR as a bot change. `results_pin_test.dart` moves with it.

## Commands

```bash
flutter test test/bots/strategic_bot_test.dart
just bot-issue           # arenas to 40 and 30, HeuristicBot, mirror, refit, drift
just arena strategic ref@master
just mirror strategic
just simulate
tool/ci.sh
tool/ci.sh all           # on the pushed head, for local-e2e
```

## Project structure

- `lib/bots/strategic_bot.dart`: `ordagoSignal`, `inDesperation`, the
  órdago branch of `_answer`; `opensWithOrdago` uses `inDesperation`.
- `test/bots/strategic_bot_test.dart`, the pins.
- `docs/ROADMAP.md`: the decision with these measurements.

## Code style

As #131–#133: named statics with doc comments, pure static predicates, no
logic by personality name, no comments beyond doc comments.

```dart
/// An órdago from a pair with something to lose comes with a strong hand:
/// the read of whoever answers it drops by this much.
static const ordagoSignal = 0.3;
```

## Boundaries

- **Always**: every number through the runner, with n and an interval;
  the roadmap in the same PR.
- **Ask first**: another `ordagoSignal`, or changing `trailingMargin`;
  anything that makes matches shorter than `ref@master`'s.
- **Never**: touch the opening rules (#132, #133), the mus, envites, or
  `HeuristicBot`; commit the exploit bots; throwaway runners.

## Success criteria

- The canonical decisions green; `tool/ci.sh` green.
- ≥ `ref@master` on the same deals at 40 and 30; not worse against
  `HeuristicBot`; hands per match not below today's; no exploit above
  50 %; personality orderings kept; drift and simulation green.

## Assumptions

1. The exploits are the threat model: a person plays like one of them
   («when I have a good hand, I órdago»), not like a bot fitting itself to
   the discount.
2. «Desperate» is exactly #133's condition, seen from the thrower; a
   person who órdagos in desperation is read the same way.
3. Only El Calculador was measured head to head.

## Result

Measured by `just bot-issue` against `ref@master` (`be8051c`), 20,000
matches per run, the same seeds as above.

- **`matchChance` refitted once and stable.** With the old constants
  the strict drift check fails at 40, deciles 1, 2, 7 and 8 (decile 1
  predicts 0.152 and 0.171 happens, tolerance 0.010); at 30 it passes.
  Refitted: 40, a 0.704 (0.698–0.710), m 0.100 (0.055–0.144); 30, a
  0.697 (0.690–0.705), m 0.105 (0.059–0.150). Refitted again with those
  in the bot: 40, a 0.704 (0.698–0.711), m 0.097; 30, a 0.698
  (0.690–0.706), m 0.095, inside the intervals. The strict drift check
  passes at every decile, to 40 and to 30.
- **Against the previous bot**: to 40, 51.8 % (51.6–52.0), 8.27 hands;
  to 30, 52.4 % (52.1–52.6), 6.10 hands.
- **Against `HeuristicBot`**: 65.4 % (64.8–66.0), the previous bot
  65.6 % (65.0–66.2), within noise; 8.05 hands both.
- **Mirror matches**: 8.35 hands against 8.18; ended by the count 57.3 %
  against 41.8 %, by an accepted órdago 42.7 % against 58.2 %.
  Acceptance by the answering pair's lead: ≤ −15 28.5 % (69.4 %);
  −14…−5 20.0 % (49.1 %); −4…4 9.5 % (21.4 %); 5…14 5.6 % (5.4 %); ≥ 15
  2.3 % (2.0 %). Openings with an órdago: ≤ −15 78.8 % (80.0 %); −14…−5
  60.1 % (62.3 %).
- **Exploits** against the new bot: every opening 16.0 % (15.5–16.6);
  lead within ±4 34.3 % (33.8–34.9); the same near the end 48.5 %
  (48.2–48.9); read ≥ 0.6 40.4 % (39.8–40.9); ≥ 0.72 43.2 % (42.7–43.8);
  ≥ 0.8 45.0 % (44.5–45.6); ≥ 0.9 49.4 % (48.9–49.8); #133 with margin
  0.0 50.5 % (50.3–50.8) and −0.1 50.8 % (50.6–51.0), the margin's
  style choice.
- **Tests**: the canonical decisions; the personality orderings and
  «each beats `RandomBot`» pass; 9 of 12 pinned decisions and both
  pinned measurements re-recorded. `match_chance_test`'s measured
  35–30 moves from 0.74 to 0.71, and #132's test of the leader's bar at
  35–25 now checks it is above 0.875 (0.882 with the flatter curve).
- **Deviations**: `inDesperation(us:, them:, target:, nextMano:)`
  instead of `throwerIsDesperate(view)`, shared with `opensWithOrdago`.
  The canonical hands: `R C 7 5` (read 0.54) at 0–0 and `R R 7 5` (0.84)
  at 30–25 refuse; `R R R 5` and `R R R R` accept; `R R R 5` against a
  desperate thrower at 35–15 (and 25–5 to 30) accepts.

## Decisions of the owner (2026-12-05)

1. **`ordagoSignal` 0.3.**
2. **#133's margin stays at 0.2.**
3. **Fewer matches ending in an accepted órdago, and longer matches, are
   fine.**

## Open questions for the owner

None.
