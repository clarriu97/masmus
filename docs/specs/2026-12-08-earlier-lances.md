Status: implemented

# What earlier pasos and envites tell (#138)

## Objective

`Knowledge` deals the hands a bot can't see from the unseen cards, keeping
only deals that agree with the declarations of pares and juego, the
partner's señas and, mostly, a hand worth cutting with for whoever cut the
mus (#97). Everything else said in the hand is ignored: a rival who passed
at the grande, or envidó at the chica, changes nothing in the deals. Only
the envites of the lance being answered count, through `betSignal`.

#138 asks to condition the deals on what was said in earlier lances, as the
cut does, and to check that it makes the estimates closer to what happens
without losing strength or shortening matches.

**Findings in one paragraph.** A bot's paso or envite says a lot about its
hand in that lance: a paso almost never comes with a hand in the top fifth
of the lance, and four envites in five come from the top three tenths. The
deals ignore it, and the squared error of `winChance` is 3–20 % higher than
it needs to be. Conditioning on pasos and envites of earlier lances wins
50.5–51.2 % against `master` for every personality; adding the pasos said
earlier in the lance being played wins 51.9–52.8 %, the biggest gain of M6.
Both make matches a little shorter, since the bots bet more where they now
know they are ahead. With `betSignal` 0.18 → 0.24 the second keeps most
of its strength (51.6–52.4 %) and the length of `master`'s matches.

## How it was measured

All through `tool/eval.dart`, 20,000 matches per run, seeds from 0; arena
win rates with the 95 % interval of the 10,000 duplicate pairs (#151),
each personality against its own `ref@master` (`158a0e4`). Two prototype
probes in `MirrorTally`, not committed, on mirror matches of El Calculador
from `master`:

- **Hands**: at the end of every hand, the real hand of whoever passed,
  envidó, raised, accepted or refused in each lance, by position from the
  mano, as a percentile of the lance among all hands that play it (ties
  half), against every hand dealt.
- **Estimates**: at every decision in a lance (615,894 at grande, 625,020
  at chica, 307,032 at pares, 104,155 at juego, 94,042 at punto),
  `winChance` with `master`'s deals and with each variant's, on the same
  random numbers and 200 samples, scored against who won the lance with the
  real hands (the partner left out when it refused, as the bot does). The
  decisions are `master`'s in every column, so the columns compare
  estimators, not bots.

This replaces #35's 600 deals: the same squared error, over every decision
of 20,000 matches.

## What a paso and an envite say

The share of hands in the top three tenths of the lance (an unconditioned
hand: about 30 %), for the first player to speak and for anyone else:

| Lance | Paso (mano / others) | Envite (mano / others) | Raise |
|---|---|---|---|
| Grande | 10 % / 12–14 % | 68 % / 66–79 % | 78–98 % |
| Chica | 8 % / 11–12 % | 57 % / 61–70 % | 76–99 % |
| Pares | 0 % / 10–18 % | 76 % / 73–83 % | 76–98 % |
| Juego | 0 % / 6–17 % | 68 % / 66–74 % | — |
| Punto | 2 % / 5–8 % | 69 % / 72–81 % | 79 % |

By tenth of the lance, against an unconditioned hand, the likelihood of a
paso is flat up to the 7th tenth, 0.4–0.8 in the 8th and 0.00–0.17 in the
top two; that of an envite is flat at about 0.1–0.3 (bluffs) up to the 7th
tenth, 0.3–0.8 in the 8th and near 1 in the top two. The mano's paso says slightly more than the
others' (it has three players behind it, none before); the difference is
small enough for one rule.

**Across lances**: a grande envite comes with pares 73 % of the time (59 %
for any hand), and its pares are in the top three tenths 71 % of the time
(about 44 %); a grande paso with pares
51 % and juego 20 % (32 %). A chica paso comes with juego 38–45 %, a chica
envite with 14–23 %. Dealing hands that justify what was said carries these
along: no rule per pair of lances is needed.

Accepting and refusing tell less and are left out (a «no quiero» at grande
looks like a paso, an accept is in between).

## The rule

`Knowledge` reads, for every other seat, its pasos and envites (an envite,
a raise or an órdago) in the lances already closed and, in variant B, its
pasos in the lance being played. A deal is kept for that seat as the cut
does: always when its hand justifies every one of them, and otherwise with a
probability, so a slow play or a bluff stays possible.

- **A paso** is justified by a hand below the 80th percentile of that lance
  (among the hands that play it); a hand above it is kept 10 % of the time.
- **An envite** is justified by a hand at the 70th percentile or above; a
  hand below it is kept 20 % of the time.
- Several unjustified things multiply their probabilities; one random number
  decides.
- The percentile of every hand in every lance is a table built once per
  rule set from `HandValue`, like the others in `_HandTables`.
- It doesn't read this seat's own moves, the envites of the lance being
  played (`betSignal` already discounts them), accepts and refusals, nor the
  mus and the discards. The mus estimates (`advantage`) and the discards
  are untouched: no lance has been played yet.

The thresholds and probabilities come from the bots' own play (the
measurements above), **not from people**: nothing here was measured against
human players, who slow-play and bluff in their own ways. 10 % and 20 %
leave room for that.

## Squared error of the estimate

Mean of (winChance − won)² over every decision of `master` in 20,000
mirror matches (lower is better):

| Lance | `master` | Pasos | Envites | A: both | B: both + pasos of the lance | B, softer (25 % / 40 %) | B without the partner |
|---|---|---|---|---|---|---|---|
| Grande | 0.1507 | 0.1507 | 0.1507 | 0.1507 | **0.1422** | 0.1433 | 0.1435 |
| Chica | 0.1622 | 0.1610 | 0.1579 | 0.1566 | **0.1462** | 0.1476 | 0.1475 |
| Pares | 0.1443 | 0.1265 | 0.1288 | 0.1196 | **0.1141** | 0.1173 | 0.1143 |
| Juego | 0.1556 | 0.1557 | 0.1557 | 0.1565 | 0.1354 | **0.1343** | 0.1351 |
| Punto | 0.1685 | 0.1600 | 0.1597 | 0.1568 | **0.1517** | 0.1530 | 0.1549 |

A lowers the error 3–17 % from the chica on (the grande has no earlier
lance); B 6–21 % in every lance. Where it gains most:

- **Pares after a rival passed earlier**: 0.1861 → 0.1192 (A) when a rival
  envidó and two rival pasos were said in earlier lances.
- **Juego**: earlier lances say little about it; the pasos before the bot in
  the juego itself say a lot (0.156 → 0.135).

Calibration doesn't improve with it: estimates were too high on average
before (grande 0.42 against 0.37 won) and B's are higher (0.45), since the
pasos before a bot make its hand look better. They are sharper, not better
centred; the bias is the one #103 found and `betSignal` and the thresholds
already absorb.

## Measurements of the bots

Against `ref@master` on the same deals, each personality against its own
(10,000 pairs, to 40 unless said); mirror matches of each (20,000).
`master`'s mirror: 8.70 / 8.73 / 8.59 / 8.48 hands and 7.95 / 7.93 / 8.04 /
8.14 tantos a hand (Calculador / Prudente / Temeraria / Farolero), 6.44
hands to 30; against `HeuristicBot` 65.0 % (64.4–65.6).

### Variants on El Calculador

| Variant | vs `ref@master` | Hands | Tantos/hand | Envites per hand (arena) |
|---|---|---|---|---|
| `master` | 50.0 % | 8.70 | 7.95 | 1.04 |
| Pasos of earlier lances | 50.9 % (50.5–51.3) | 8.68 | | 1.06 |
| Envites of earlier lances | 50.2 % (49.7–50.6) | 8.63 | | 1.09 |
| **A: both** | **51.1 % (50.7–51.6)** | 8.61 | 8.01 | 1.10 |
| A, opening at 0.68 | 50.5 % (50.1–50.9) | 8.66 | 7.97 | 1.04 |
| **B: both + pasos of the lance** | **52.7 % (52.3–53.2)** | 8.52 | 8.11 | 1.21 |
| B, opening at 0.68 | 51.8 % (51.3–52.2) | 8.55 | 8.09 | 1.16 |
| B, opening at 0.72 | 51.2 % (50.8–51.6) | 8.58 | 8.06 | 1.10 |
| B, `betSignal` 0.20 | 52.7 % (52.3–53.2) | 8.61 | 8.03 | 1.20 |
| B, `betSignal` 0.22 | 52.5 % (52.1–53.0) | 8.66 | 7.97 | |
| **C: B, `betSignal` 0.24** | **52.4 % (52.0–52.9)** | **8.74** | 7.90 | |

### Every personality

| | A | B | C |
|---|---|---|---|
| El Calculador | 51.1 % (50.7–51.6), 8.61 hands | 52.7 % (52.3–53.2), 8.52 | 52.4 % (52.0–52.9), 8.74 |
| El Prudente | 50.5 % (50.1–51.0), 8.63 | 52.8 % (52.3–53.2), 8.54 | 52.1 % (51.6–52.5), 8.73 |
| La Temeraria | 51.2 % (50.8–51.6), 8.50 | 52.4 % (52.0–52.9), 8.44 | 52.3 % (51.9–52.8), 8.69 |
| El Farolero | 51.0 % (50.6–51.5), 8.40 | 51.9 % (51.5–52.4), 8.32 | 51.6 % (51.1–52.0), 8.60 |
| To 30, El Calculador | 51.0 % (50.6–51.4), 6.36 | 52.2 % (51.8–52.7), 6.30 | 52.0 % (51.5–52.4), 6.45 |
| vs `HeuristicBot` | 65.1 % (64.5–65.7) | 66.2 % (65.6–66.8) | 65.2 % (64.5–65.8) |

Tantos a hand in the mirror, A / B / C: Calculador 8.01 / 8.11 / 7.90,
Prudente 8.00 / 8.11 / 7.92, Temeraria 8.10 / 8.18 / 7.93, Farolero 8.21 /
8.27 / 8.01. Acceptance in the arena (El Calculador): 13.4 % `master`,
13.0 % A and B, 11.6 % C; La Temeraria 16.9 % B, 14.9 % C; El Farolero
16.0 % B, 14.3 % C. C is as long as `master` for every personality and to
30.

**Why matches get shorter.** With the pasos before it, a bot that speaks
later knows it is ahead more often and opens more: grande envites per hand
0.68 → 0.74, chica 0.59 → 0.71 (B), and grande and chica go en paso half as
often (0.17 → 0.09 and 0.27 → 0.13 tantos a hand). More refused envites pay
1 at once instead of the lance at the count, and accepted ones pay 2 more.
Raising the opening threshold gives back the length but takes the gain with
it; `betSignal` gives it back keeping the gain: answering envites more
carefully refuses more of them, and an envite now says more, since it comes
from a bot that knows more.

### Cost

`just arena strategic ref@master 10000 --no-cache` on the M4: 1 min 18 s for
`master`, 1 min 35 s–1 min 52 s for the variants (+20–45 %; the fanless
machine throttles, so ±10 s). Rejected deals cost the time: a seat with
several moves that its hand doesn't justify is dealt again up to the 100
tries. Envites cost more than pasos (few hands justify them). Within what a
bot issue can afford; at the table a bot thinks for 1.2–3.2 s and an
estimate takes milliseconds.

## Recommendation

**C**: condition the deals on the pasos and envites of the lances already
played and on the pasos said before in the lance being played, and raise
`betSignal` from 0.18 to 0.24. It is the biggest strength gain of M6
(51.6–52.4 % against `master` for every personality, 52.0 % to 30),
better estimates in every lance, and matches as long as now.

**A** alone, if the owner prefers the issue's scope and no other constant
moved: +0.5–1.2 points, about −0.1 hands per match.

## Canonical decisions for the unit tests

In `test/bots/estimate_test.dart`, hands built from explicit cards, a
stacked log, many samples:

1. **What is read**: the other seats' pasos and envites of the lances
   played and their pasos earlier in this one; never this seat's own
   moves, answers, or the envites of the lance being played (`betSignal`
   does).
2. **A rival's envite at grande makes pares harder**: after a rival envidó
   at the grande, `winChance(pares)` with a pair of sotas is lower than
   with that rival passing.
3. **A rival mano's paso at grande makes it easier** for the postre with a
   king, a caballo, a seven and a five: `winChance(grande)` goes up.
4. **A bluff stays possible**: after a rival's envite at the chica, it is
   still dealt, now and then, a chica below `enviteAt`, less than half as
   often as with nothing said.
5. **The percentile table** agrees with `compareHands` on random pairs of
   hands that play the lance, is 0.5 on average, and is null for a hand
   that doesn't play it.

In `test/bots/strategic_bot_test.dart`: the postre, after three pasos at
the grande, opens it with a king, a caballo, a six and a four (it passed
with them before) and still passes with a king and small cards. #133's
test of an órdago in desperation moves from R-C-7-4 to R-S-6-4: after three
pasos, R-C-7-4 now reads strong enough for an órdago at level scores.

## Must not regress

Over 20,000 matches, same deals, `just bot-issue` against `master`:

- ≥ 50 % against `ref@master` to 40 and to 30; every personality ≥ 50 %
  against its own `ref@master`.
- Against `HeuristicBot` within or above `master`'s interval (64.4–65.6 %).
- The personality orderings of `strategic_bot_test.dart` and each beating
  `RandomBot`.
- Mirror hands per match to 40 ≥ 8.70 for El Calculador (`master`), to 30 ≥
  6.44; no personality shorter than in `master` by more than 0.05.
- The squared error of the estimate lower than `master`'s in every lance.
- `just drift` passes, or `matchChance` is refitted; the pins are
  re-recorded as a bot change.

## Discarded variants

- **Pasos or envites alone**: each gains less than both (50.9 %, 50.2 %).
- **Raising the opening threshold** to keep the length: 0.68 or 0.72 keeps
  8.55–8.58 hands and loses half the gain or more.
- **Softer keeps** (25 % a paso, 40 % an envite): a little worse estimates
  in four lances out of five; not measured in the arena.
- **Leaving the partner out**: the partner's moves help the estimates as
  much as a rival's; no reason to skip them (its señas already restrict its
  hand, and both apply).
- **A likelihood table per tenth instead of two thresholds**: the
  measurements show two steps (flat, then near zero or one), which the
  thresholds already are; 100 fitted numbers for little more.

## Changes (phase 2, after approval)

1. `_HandTables`: a percentile per lance and hand key, built from the
   strengths it already has.
2. `Knowledge`: reads the other seats' pasos and envites from the log as
   described, and `_deal` keeps a deal by them as it does by the cut, with
   the four constants (`pasoAt` 0.8, `pasoKeep` 0.1, `enviteAt` 0.7,
   `enviteKeep` 0.2) named and documented.
3. `StrategicBot.betSignal` 0.18 → 0.24 (if C).
4. `just bot-issue`; refit `matchChance` if `just drift` fails; re-record
   `decisions_pin_test.dart` and `results_pin_test.dart`; `just simulate`.
5. `docs/ROADMAP.md`: the M6 row, a decision for #138 with these
   measurements, and #136 and #137, closed without a change.

## Boundaries

- Always: measurements through `tool/eval.dart`, 20,000 matches, one at a
  time; tests first.
- Ask first: any other constant of the bot; reading accepts and refusals.
- Never: ship a variant that loses to `ref@master` on the same deals or
  shortens matches beyond the margin above.

## Decisions of the owner

1. Implement C: the pasos and envites of the lances played and the pasos
   said before in the lance being played, with `betSignal` 0.18 → 0.24.
2. Yes to reading the pasos of the lance being played.
3. Yes to `betSignal` 0.24 in the same change.

## Implemented

Measured with the implementation (`just bot-issue` against `master`,
20,000 matches a run, `matchChance` refitted): 52.4 % (52.0–52.8) against
`ref@master` to 40, 52.0 % (51.6–52.4) to 30, 65.2 % (64.5–65.8) against
`HeuristicBot` (the bot before 65.0 %); El Prudente 52.1 % (51.7–52.5), La
Temeraria 52.3 % (51.9–52.8), El Farolero 51.6 % (51.1–52.0), each against
its own. Mirror matches of 8.74 hands to 40 (8.70 before) and 6.45 to 30
(6.44); El Prudente 8.73, La Temeraria 8.69, El Farolero 8.60. The refit:
40, a 0.721, m 0.095; 30, a 0.704, m 0.080, with a second refit inside the
intervals. The strict drift check fails at deciles 0 and 9 by about 0.001
beyond its tolerance, to 40 and to 30, with the old constants and the new:
the logistic form misses the tails, as after #157. Every pinned decision
and both pinned measurements were re-recorded.
