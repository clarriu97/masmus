Status: draft

# The cut of the mus and the score (#136)

## Objective

#136 asks the pair that is losing to cut the mus sooner, so that it can
throw #133's órdago with the hand it holds, and leaves the leader's side
to measurement. Its figures come from `eedc692`, before every M6 change
and #151. Re-measured on `master` (`158a0e4`), **cutting sooner when
behind loses, for every threshold and shift tried. What wins is the other
side: the leader cutting sooner.** Every mus is a fresh deal for both
pairs, more chances for whoever needs luck; the pair ahead gains by
taking them away, the pair behind loses by giving them up.

The question for the owner: close #136 without a change, or turn it
around (the leader cuts sooner), which wins a little, makes matches a
little longer and gives mus less often, against what #159 is after.

## Evidence on `master`

All through the runner, to 40 unless said, seeds from 0, 20,000 matches
per run; win rates with the 95 % interval from the 10,000 duplicate pairs
(#151). The cut rates and «what follows a cut» come from a prototype probe
in `MirrorTally` (each mus decision by the deciding pair's `matchChance`
at the deal, with this hand's mano, and by seat; each hand by who cut).
Hands of mus corrido are left out: the score is 0–0 and the mano moves.
Not part of this change.

### The cut rate ignores the score

El Calculador, mirror matches, the share of mus decisions that cut:

| `matchChance` of the deciding pair | Not mano | Mano | Decisions |
|---|---|---|---|
| < 0.1 | 41.0 % | 48.0 % | 11,604 |
| 0.1–0.2 | 41.1 % | 48.8 % | 26,555 |
| 0.2–0.3 | 41.0 % | 48.5 % | 34,258 |
| 0.3–0.5 | 41.4 % | 48.6 % | 100,095 |
| 0.5–0.7 | 41.1 % | 48.6 % | 98,256 |
| 0.7–0.8 | 41.2 % | 48.2 % | 35,073 |
| 0.8–0.9 | 40.5 % | 47.8 % | 26,613 |
| ≥ 0.9 | 41.2 % | 48.2 % | 11,526 |

By the issue's four situations (within 10 of the target is «close»): both
far 44.8 %, us far / them close 44.7 %, us close / them far 44.6 %, both
close 44.9 %. The other personalities are as flat at their own level: El
Prudente 36–37 % / 42–43 %, La Temeraria 51 % / 62 %, El Farolero 45 % /
54 %. Mus is given 0.114 times a hand (El Calculador), 0.173 (El
Prudente), 0.043 (La Temeraria), 0.078 (El Farolero).

### What follows a cut by the pair behind

Hands by the pair's `matchChance`, El Calculador: the rivals cut, or the
pair cut. A pair cuts about half the hands in every band.

| `matchChance` | Órdago by the pair (rivals cut / pair cut) | Net tantos of the hand | Pair wins the match |
|---|---|---|---|
| < 0.1 | 73.0 % / 88.2 % | −1.02 / +4.10 | 3.1 % / 8.7 % |
| 0.1–0.2 | 45.9 % / 56.5 % | −1.86 / +3.01 | 11.0 % / 20.6 % |
| 0.2–0.3 | 21.8 % / 29.3 % | −2.34 / +2.72 | 19.4 % / 32.9 % |

A pair behind that cuts reaches the órdago of #133 more often and wins
more, but only because it cuts with good cards: the comparison is of hands
the bot chose to cut, not of the same hands cut or not. The arena answers
the causal question, below.

## Prototype

In the mus branch of `choose`, the advantage gets a shift by the pair's
`matchChance` at the deal (with this hand's mano):

```
cut when advantage + manoBonus? + daring + cutShift ≥ cutAt
cutShift = trailingCutShift  if matchChance < trailingCutAt
                             (and, in one variant, the rivals within 10)
         = leaderCutShift    if matchChance ≥ leaderCutAt
         = 0                 otherwise
```

A positive shift cuts sooner. Boldness still moves the cut through
`cutDaring`, as today. The first hand (0–0) is never shifted.

## Measurements

### Every variant, El Calculador

Against `ref@master:calculador` on the same deals; mirror matches of the
variant.

| Variant | vs `ref@master` | Hands (arena) | Hands (mirror) | Mus per hand |
|---|---|---|---|---|
| `master` | — | — | 8.70 | 0.114 |
| behind < 0.2 cuts sooner, +1 | 49.9 % (49.7–50.1) | 8.74 | 8.79 | 0.098 |
| behind < 0.2, +2 (the issue's) | **49.8 % (49.6–50.0)** | 8.77 | 8.83 | 0.090 |
| behind < 0.2, +4 | 49.8 % (49.6–50.0) | 8.77 | 8.84 | 0.090 |
| behind < 0.3, +2 | 49.8 % (49.5–50.1) | 8.82 | 8.95 | 0.070 |
| behind < 0.3 with the rivals within 10, +2 | 49.9 % (49.7–50.1) | 8.76 | 8.83 | 0.092 |
| behind < 0.2 gives mus more, −1 | 50.1 % (49.9–50.3) | 8.67 | 8.64 | 0.125 |
| leader ≥ 0.8 gives mus more, −1 | 49.8 % (49.6–49.9) | 8.68 | 8.67 | 0.125 |
| leader ≥ 0.7 cuts sooner, +1 | 50.3 % (50.1–50.6) | 8.76 | 8.83 | 0.085 |
| leader ≥ 0.8 cuts sooner, +1 | 50.3 % (50.1–50.5) | 8.74 | 8.77 | 0.098 |
| **leader ≥ 0.8 cuts sooner, +2** | **50.3 % (50.1–50.5)** | 8.76 | 8.81 | 0.090 |
| leader ≥ 0.9 cuts sooner, +2 | 50.0 % (49.9–50.1) | 8.72 | 8.74 | 0.107 |
| behind −1 and leader +2 | 50.4 % (50.2–50.7) | 8.72 | 8.81 | 0.090 |

+2 already makes almost every decision in the band a cut (89 % not mano,
97 % mano), so +4 changes nothing more. In mirror matches «the pair behind
cuts sooner» and «the leader cuts sooner» look alike (the same hands lose
their mus); the arena tells them apart: the same fewer rounds of mus help
whoever is ahead.

### The issue's rule and the leader's rule, every personality

Each against its own `ref@master`; mirror hands and mus per hand against
`master`'s.

| Personality | Behind < 0.2, +2 | Leader ≥ 0.8, +2 | Mirror hands: `master` → behind / leader | Mus per hand: `master` → either |
|---|---|---|---|---|
| El Calculador | 49.8 % (49.6–50.0) | 50.3 % (50.1–50.5) | 8.70 → 8.83 / 8.81 | 0.114 → 0.090 |
| El Prudente | **49.7 % (49.5–49.9)** | **50.4 % (50.2–50.6)** | 8.73 → 8.89 / 8.87 | 0.173 → 0.139 |
| La Temeraria | 50.0 % (49.8–50.2) | 50.0 % (49.8–50.2) | 8.59 → 8.63 / 8.62 | 0.043 → 0.034 |
| El Farolero | 50.0 % (49.8–50.2) | 50.0 % (49.8–50.2) | 8.48 → 8.56 / 8.55 | 0.078 → 0.062 |

The issue's rule loses for the two careful personalities and is even for
the bold ones (who already cut the most). The leader's rule wins for the
careful ones and is even for the bold ones. Neither loses ground on how
matches end: ended by the count 56.1 % → 56.1 % (El Calculador).

### The leader's rule, beyond El Calculador at 40

- **To 30**: 50.3 % (50.1–50.5) against `ref@master`, 6.47 hands; mirror
  6.45 → 6.50 hands, mus 0.114 → 0.094 a hand.
- **Against `HeuristicBot`**: 65.0 % (64.4–65.6), the same as `master`'s
  65.0 % (64.4–65.6); 8.31 hands against 8.19.

## Proposal

**Close #136 without a change.** The rule the issue asks for loses (49.7 %
and 49.8 % for the careful personalities, the lower bound below 50 % for
both), and its done criteria («the trailing pair cuts at least as often as
the leader») point the way the measurements say not to go.

The alternative, for the owner to choose:

- **The leader cuts sooner** (`leaderCutAt` 0.8, `leaderCutShift` 2.0):
  +0.3 points (El Calculador), +0.4 (El Prudente), even for the bold ones,
  the same against `HeuristicBot`, +0.1 hands a match. But it gives mus
  20 % less often (0.114 → 0.090 a hand), when people give it about three
  times as often as the bots already (#159). The gain is small, and #159
  is likely to change the mus decision anyway; measuring the leader's cut
  again inside #159 costs nothing.

So the recommendation is to close #136 and carry the finding (mus helps
the pair behind, the leader gains by cutting) into #159.

If the owner wants the leader's rule now, phase 2 implements it as
below.

## The rule, if adopted

```dart
/// A pair whose chance of winning the juego is at least [leaderCutAt]
/// cuts the mus sooner: every mus is a new deal for the rivals too, and
/// the pair ahead needs no luck. Its advantage moves by [leaderCutShift].
static const leaderCutAt = 0.8;
static const leaderCutShift = 2.0;
```

- A pure static `cutShift(us:, them:, target:, mano:)` (the shape of
  `inDesperation`), used by the mus branch of `choose`; no shift for the
  pair behind.
- Personalities move it only through `cutDaring`, as today.

### Canonical decisions (unit tests)

In `test/bots/strategic_bot_test.dart`, over seeds 0–4 with the file's
helpers, not mus corrido, the leader's hand picked to sit just below the
cut today (advantage between −2 and −0.5 over 20,000 samples, e.g. a pair
of sotas with 31, measured in phase 2):

1. **The leader cuts**: at 37–10, that hand cuts (today: mus).
2. **Level, it asks for mus**: at 10–10, the same hand asks for mus.
3. **The pair behind is as today**: at 10–37, the same hand asks for mus.
4. **`cutShift`**, exact: 0.8 boundary on both sides; 0 at 0–0; 0 for any
   pair below 0.8.

## What must not regress (if adopted)

- **Against the previous bot**, every personality, 20,000 matches: lower
  bound ≥ 50 %, or within noise of 50 % for La Temeraria and El Farolero
  (today 50.0 %, 49.8–50.2); to 40 and to 30.
- **Against `HeuristicBot`**: not below `ref@master` on the same deals.
- **Hands per match**: not below `ref@master`'s (arena and mirror).
- **Personalities**: the orderings in `strategic_bot_test.dart` and each
  beating `RandomBot`.
- **`matchChance` drift**: `just drift`; refit if it fails.
- **Simulation**: `just simulate`.

**Pins**: `decisions_pin_test.dart` moves wherever a leader's mus decision
flips; re-recorded as a bot change, with `results_pin_test.dart`.

## Commands

```bash
flutter test test/bots/strategic_bot_test.dart
just bot-issue
just arena strategic:<personality> ref@master:<personality>
just arena strategic ref@master 10000 --target 30
just arena strategic heuristic
just mirror strategic:<personality> --matches 20000
just simulate
tool/ci.sh
tool/ci.sh all
```

## Project structure

- `lib/bots/strategic_bot.dart`: `leaderCutAt`, `leaderCutShift`,
  `cutShift`, the mus branch of `choose`.
- `test/bots/strategic_bot_test.dart`, the pins.
- `docs/ROADMAP.md`: the M6 row and a decision, adopted or closed.

## Boundaries

- **Always**: every number through the runner, all four personalities.
- **Ask first**: any shift for the pair behind; another threshold or
  shift for the leader.
- **Never**: touch envites, órdagos or discards; `HeuristicBot`; commit
  the probe or the prototype.

## Discarded

- **The issue's rule** at thresholds 0.2 and 0.3, shifts +1, +2 and +4,
  with or without the rivals within 10: 49.8–49.9 % for El Calculador,
  49.7 % for El Prudente.
- **The pair behind gives mus more** (−1): 50.1 % (49.9–50.3), even, and
  matches shorter (8.67 hands in the arena, 8.64 in the mirror).
- **The leader gives mus more** (−1): 49.8 % (49.6–49.9), shorter.
- **The leader at 0.9**: 50.0 %, too rare to matter; at 0.7 +1 it wins
  the same as at 0.8 and changes more hands.
- **Both together** (behind −1, leader +2): 50.4 % (50.2–50.7), within
  noise of the leader's rule alone, with one more constant.

## Assumptions

1. A gain of 0.3–0.4 points is the size of the M6 changes the owner
   accepted (#129, #132, #157), so it is worth asking about, not worth
   doing unasked against #159's direction.
2. The sources on the pair behind cutting (Wikipedia, casino.es) disagree
   with each other and none is measured; the arena outranks them.

## Open questions for the owner

1. **Close #136 without a change** (recommended), **or adopt the leader's
   rule** (the leader cuts sooner, +0.3/+0.4 points, a little longer
   matches, 20 % less mus)?
2. If closed: **carry «the leader gains by cutting, the pair behind by
   mus» into #159** as a lead to measure there?
