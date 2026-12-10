Status: accepted (nothing worth changing: #159 closed without a change)

# How often the bots give mus (#159)

## Objective

Measured in #157, the bots play 0.11 rounds of discards a hand; people at
Ludoteka 0.34. A table where somebody cuts nine hands in ten doesn't feel
like Mus. Raising `cutAt` to 1.0 gives 0.26 mus a hand but loses 48.7 %
(48.1–49.2) against `ref@master` and shortens matches from 8.35 to 7.68
hands.

#159 asks: who cuts and with what; whether cutting this often is right
for the bots or a flaw of the estimate; and whether some way of giving mus
more often doesn't lose on the same deals nor shorten matches. If not, say
so and close.

**Findings in one paragraph.** For the bots, cutting is right nearly
always. Played out both ways at every mus decision, a mus costs whoever
gives it in every band of hands but the weakest, which already give mus
99 % of the time. Only the pair far behind gains by a mus, and there the
rivals are the leader, who wants to cut. Every way of giving mus more
often that was measured shortens matches, by about 5 hands per extra
round of mus a hand, and those that let a mus happen more lose 0.3–0.8
points. **Nothing is worth changing**: the gap with people is a difference
of style that a rule can't close without losing and shortening matches.

## How it was measured

On `master` at `5a24f90` (after #141), El Calculador unless said.

- **A probe**, not committed: 4,000 mirror matches to 40 (seeds 0–3,999),
  77,660 mus decisions. At each one, the rest of the hand is played 8
  times after «mus» and 8 times after «no hay mus». Both branches use the
  same stock shuffle and the same bot streams, and the four bots go on as
  they play (after a «mus», whoever speaks next may still cut). The value
  of a branch is the deciding pair's `matchChance` once the hand is counted
  (1 or 0 if the match ended). ΔW is mus minus cut, in points of a match,
  with its 95 % interval over decisions.
- **Variants**: prototype knobs in `StrategicBot` and `Knowledge`, not
  committed. With every knob off the arena gives exactly 50.0 %
  (50.0–50.0). Each variant was run through `tool/eval.dart`, 20,000
  matches per run, seeds from 0: `just arena strategic ref@master` (the
  interval from the 10,000 duplicate pairs) and `just mirror` (hands per
  match, rounds of mus per hand).

## Who cuts, and with what

45 % of mus decisions are cuts: 49 % as mano, 39–44 % in the other seats.
The cut follows `StrategicBot`'s estimate: the advantage en paso, plus 0.4
as mano and ±1.5 per unit of boldness from the middle. Only 12 % of hands
not `worthCutting` are cut, against 81 % of those that are. The score
doesn't enter: the cut rate is 45 % in every `matchChance` band, as #136
found. Mus per hand: 0.114.

## What a mus would have given

ΔW by the advantage the cut is decided on (hands not in mus corrido, 68,896
decisions):

| Advantage + mano bonus | Decisions | Cut | ΔW mus − cut |
|---|---|---|---|
| < −2 | 3,881 | 1 % | +0.14 ± 0.26 |
| −2…−1 | 17,415 | 5 % | −0.22 ± 0.11 |
| −1…0 | 16,841 | 18 % | −0.46 ± 0.12 |
| 0…1 | 8,488 | 60 % | −1.29 ± 0.18 |
| 1…2 | 6,614 | 95 % | −1.96 ± 0.21 |
| ≥ 2 | 15,657 | 100 % | −1.99 ± 0.13 |

- **Not `worthCutting`**: −0.37 ± 0.08. **`worthCutting`**: −1.61 ± 0.09.
- **By speaking position**: first −0.33 ± 0.07, second −1.37 ± 0.12, third
  −0.75 ± 0.18. Last −3.73 ± 0.32: everyone else gave mus, so a mus always
  follows.

ΔW by the deciding pair's `matchChance` (W):

| Advantage | W < 0.2 | 0.2–0.8 | W ≥ 0.8 |
|---|---|---|---|
| < −2 | +0.42 ± 0.74 | +0.25 ± 0.30 | −0.96 ± 0.67 |
| −2…−1 | +0.60 ± 0.27 | −0.28 ± 0.13 | −0.65 ± 0.32 |
| −1…0 | +0.35 ± 0.33 | −0.59 ± 0.14 | −0.40 ± 0.37 |
| 0…1 | +0.34 ± 0.57 | −1.48 ± 0.20 | −1.58 ± 0.49 |
| 1…2 | −0.28 ± 0.64 | −2.15 ± 0.24 | −2.30 ± 0.53 |
| ≥ 2 | +0.31 ± 0.42 | −2.31 ± 0.15 | −2.01 ± 0.34 |

## Is cutting this often right?

**Yes, for the bots.** By their own continuation they give mus slightly
too often, not too seldom.

- **A cut is read as a good hand** (#97): rivals deal the cutter a hand
  worth cutting, bluff less into it and answer its envites more carefully.
- **In mus corrido the cutter becomes mano.**
- **A mus adds pares and juego to the hand**: more tantos, more variance.
  That suits only the pair far behind, the one exception in the table.

**The estimate is not the flaw.** A mus decided on what the discards would
give (the issue's second point) would cut more, not less: in every band but
the weakest, the hand after a mus is worth less to whoever asked for it.

## Giving mus more often, measured

| Variant | vs `ref@master` | Hands (mirror) | Mus per hand |
|---|---|---|---|
| `master` | — | 8.70 | 0.114 |
| The pair far behind (W < 0.2) gives mus with almost anything (advantage −3) | 49.7 % (49.5–50.0) | 8.52 | 0.146 |
| Mixing: a hand within 1 point above the cut gives mus half the time | 49.5 % (49.1–50.0) | 8.43 | 0.174 |
| The first to speak gives mus more (advantage −1) | 49.7 % (49.3–50.2) | 8.57 | 0.144 |
| Reading who said mus in the lances (dealt, mostly, a hand not worth cutting) | 50.2 % (49.8–50.6) | 8.62 | 0.114 |
| The same, and the first to speak −1.5 | 49.2 % (48.7–49.7) | 8.40 | 0.157 |
| W < 0.2 gives mus (−3), the leader W ≥ 0.8 cuts sooner (+2) | 49.9 % (49.6–50.2) | 8.79 | 0.091 |

Earlier measurements:

- **#136** (`158a0e4`): the pair behind giving mus more (−1) 50.1 %
  (49.9–50.3), 8.64 hands, 0.125 mus; the leader cutting sooner (+2)
  50.3 % (50.1–50.5), 8.81 hands, 0.090 mus.
- **#159's own text**: `cutAt` 1.0 48.7 %, 7.68 hands, 0.26 mus.

**What these show**:

- **Every variant that gives mus more shortens matches**, about 5 hands
  per extra round of mus a hand. The milestone's limit of 0.05 hands
  allows at most 0.01 more mus a hand: not measurably closer to 0.34.
- **The variants that let a mus happen more** (the first to speak, mixing)
  also lose, as the probe predicted.
- **The trailing pair's gain** in the probe doesn't survive the arena.
  Pairing it with the leader cutting sooner gives mus less often.
- **Reading who said mus** is a better estimate, not more mus, and its
  +0.2 is inside the interval.

Since no variant passes the screening with El Calculador, none was run for
the other personalities, to 30 or against `HeuristicBot`.

## Decision

Nothing worth changing; #159 is closed without a change. The bots cut the
way that wins for them. People give mus three times as often for reasons
of style and taste that the bots' play doesn't reward.

**Left for later**: the bots don't read who said mus. Reading it gives
+0.2 (49.8–50.6), not shown. #139's reading of the cards asked for stays
out too: with mus at 0.11 a hand there are still few discards to read.
