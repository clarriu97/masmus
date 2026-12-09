Status: draft

# What the cards asked for tell (#139)

## Objective

`Knowledge` deals the hands a bot can't see from the unseen cards, keeping
only deals that agree with the declarations of pares and juego and the
partner's señas and, mostly, with the cut (#97) and the pasos and envites
said (#138). How many cards each player asked for in the discards
(`Discarded` in `lib/game/event.dart`) is in the log and ignored.

#139 asks to deal each player a hand consistent with how many cards it
asked for, on the idea that whoever asks for one card holds a made hand and
whoever asks for four holds nothing, and to check that it makes the
estimates closer to what happens without losing strength or shortening
matches.

**Findings in one paragraph.** After a round of discards every hand is far
better than a random one, and the bots' own estimates ignore it: in those
hands they overrate their chance at the grande by 23 points (0.59 estimated
against 0.36 won). The number asked for says what was kept, but not the way
the issue assumes: the bots ask for 2 or 3 cards nine times in ten, keeping
figures for the juego and the grande, so a hand after asking for 2 or 3 is
strong at the grande (57–59 % in its top three tenths, 34 % for any hand)
and has juego 55–63 % of the time (32 %). Asking for 1 is rare (4 %) and
asking for 4 tells little. Conditioning the deals on it cuts the squared
error of the grande estimate by a third, and of the pares by a tenth, in
hands with discards. **But the bots give mus in 11 % of hands**, so the
best variant wins only 49.9–50.5 % against `master` per personality,
50.1 % to 30: a better estimate that barely shows in the matches. The
recommendation is no change now, and to measure it again with #159.

## How it was measured

All through `tool/eval.dart`, 20,000 matches per run, seeds from 0; arena
win rates with the 95 % interval of the 10,000 duplicate pairs (#151),
each personality against its own `ref@master` (`258cf42`). Two prototype
probes in `MirrorTally`, not committed (kept in the session notes with the
prototype diff):

- **Hands**: at the end of every hand that reached the lances, each seat's
  real hand by the number of cards it asked for in the last discard, against
  hands with no discard and every hand: pares, juego, la 31, and the
  percentile of the grande, the chica and the pares (#138's table). And at
  every discard, what the bot kept and how many cards `HeuristicBot`'s rule
  would have thrown from the same hand. Mirror matches of all four
  personalities.
- **Estimates**: at every decision in a lance where a rival had discarded
  (62,694 at grande, 71,990 at chica, 37,815 at pares, 33,286 at juego, 600
  at punto, in mirror matches of El Calculador), `winChance` with
  `master`'s deals and with each variant's, on the same random numbers and
  200 samples, scored against who won the lance with the real hands. The
  decisions are `master`'s in every column, so the columns compare
  estimators, not bots. Decisions in hands without discards are left out:
  no variant changes them.

**Which discard counts.** The last. 70,216 of 695,306 hands (10.1 %) had one
round of discards and 514 (0.07 %) two or more; in those few, what was kept
in the last round is what the hand still holds. Reading all the rounds
would add a rule for 0.7 % of the hands with discards.

## What asking for cards says

Hands that reached the lances, pooled over the four personalities (the
shares by personality differ by a point or two; the asks for 1 and 4 are a
little more common with El Prudente, who gives mus most):

| Asked for | Share of discards | Pares | Medias or duples | Juego | La 31 | Grande, top 3 tenths | Grande, bottom 3 | Chica, top 3 tenths | Worth cutting |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 3.6 % | 83 % | 20 % | 57 % | 21 % | 38 % | 23 % | 21 % | 67 % |
| 2 | 43.1 % | 69 % | 16 % | 63 % | 17 % | 57 % | 11 % | 22 % | 73 % |
| 3 | 45.4 % | 65 % | 13 % | 55 % | 17 % | 59 % | 7 % | 14 % | 64 % |
| 4 | 7.9 % | 61 % | 11 % | 39 % | 13 % | 44 % | 19 % | 24 % | 55 % |
| No discard | | 59 % | 10 % | 29 % | 10 % | 32 % | 30 % | 29 % | 48 % |
| Any hand | | 59 % | 10 % | 32 % | 11 % | 34 % | 28 % | 28 % | 50 % |

- **Every discard improves the hand**, even asking for 4 (juego 39 %
  against 29 %): the hand that reaches the lances is the one after the
  draw, and the round only ends when someone cuts.
- **What is kept**: asking for 3, a king 58 %, a caballo 22 %, a sota 19 %;
  for 2, two figures 72 % (caballo-rey and sota-rey 30 % each, sota-caballo
  13 %) or a pair of aces 18 %; for 1, sota-caballo-rey 18 % or a pair and
  an ace 23 %. The bots discard toward the juego and the grande, not toward
  pares, so the issue's «one card, a made hand» holds for pares and la 31
  but not for the grande.
- **`HeuristicBot`'s rule** (keep kings, aces and pairs) asks for the same
  number as the bot 62 % of the time when the bot asked for 1, 60 % for 2,
  30 % for 3 and 6 % for 4. It is a poor model of what the bots keep: it
  throws the caballos and sotas they keep for the juego.

## The variants

Each one keeps a deal for a seat that discarded by the number it asked for
in the last discard, as #97 and #138 keep a deal by the cut and by what was
said: always when the hand fits, and otherwise with a probability.

- **Heuristic** (the issue's idea, A): the hand must have at least 4 − n
  cards that `HeuristicBot`'s rule keeps (kings, aces, cards in a pair; a
  hand where all four are kept counts three, as the rule throws one);
  otherwise it is kept 20 % of the time.
- **Figures**: the same with figures and cards in a pair, closer to what
  the bots keep.
- **Table by hand** (B, upper bound): the likelihood of each hand (its
  four effective ranks) given the number asked for, against a random hand,
  learned from 282,920 hands of the mirror matches, smoothed, over the
  ratio that the best 5 % of the hands reach. 4 × 330 learned numbers.
- **Table by tenth of the grande** (B, cheap): the same likelihood by tenth
  of the grande only: 4 × 10 numbers.

### Squared error of the estimate

Mean of (winChance − won)² over every decision of `master` in a lance after
a rival discarded, 20,000 mirror matches of El Calculador (lower is
better), with the mean estimate and how often it was won:

| Lance | `master` | Heuristic | Figures | Table by hand | Table by hand, not for the cutter | Table by tenth | Mean estimate `master` / tenth / won |
|---|---|---|---|---|---|---|---|
| Grande | 0.1878 | 0.1793 | 0.1785 | 0.1252 | 0.1408 | **0.1217** | 0.59 / 0.43 / 0.36 |
| Chica | 0.1523 | 0.1526 | 0.1503 | **0.1455** | 0.1471 | 0.1499 | 0.33 / 0.42 / 0.38 |
| Pares | 0.1301 | 0.1301 | 0.1300 | **0.1149** | 0.1184 | 0.1161 | 0.52 / 0.43 / 0.41 |
| Juego | **0.1406** | 0.1431 | 0.1411 | 0.1633 | 0.1498 | 0.1486 | 0.49 / 0.52 / 0.43 |
| Punto | 0.1337 | 0.1364 | 0.1275 | 0.1301 | 0.1287 | **0.1213** | 0.45 / — / 0.36 (600) |

- **The grande** gains most: −35 % with the tenth table. `master` deals the
  rivals random hands where they hold figures kept for the juego.
- **The juego gets worse** with both tables (+6 % tenth, +16 % by hand):
  the estimate rises (0.49 → 0.52) when it should fall (0.43 won). Hands
  dealt to look like the kept figures make 40 and 37 more often than the
  31s the rivals declaring juego hold. Not resolved; the tenth table, which
  conditions only on the grande, hurts it least.
- **The heuristic rule** helps only the grande, a little (−5 %), and harms
  the juego: it models other discards than the bots'.
- **Evidence counted twice**: leaving the cutter out (its cut is already
  read by #97) makes every lance but the juego worse, so the cut and the
  discard say different things and both are kept. #138's filter applies on
  top of either; nothing in these numbers suggests they overlap: #138 reads
  the lances, this the draw before them.

### Measurements of the bots

Against `ref@master` on the same deals (10,000 pairs, to 40 unless said),
mirror matches of each (20,000). `master`'s mirror: 8.74 / 8.73 / 8.69 /
8.60 hands (Calculador / Prudente / Temeraria / Farolero), 6.45 hands to 30,
7.90 tantos a hand (El Calculador), 47.8 % of matches ended by an órdago;
against `HeuristicBot` 65.2 % (64.5–65.8). A control with the filter in the
code and turned off gives exactly 50.0 % against `ref@master`.

| Variant | vs `ref@master` | Hands | Tantos/hand |
|---|---|---|---|
| Heuristic (A) | 49.7 % (49.4–50.0) | 8.74 | 7.90 |
| Table by hand (B) | 50.2 % (49.9–50.5) | 8.75 | 7.89 |
| Table by tenth (B) | **50.4 % (50.1–50.7)** | 8.76 | 7.89 |
| Table by tenth, not for the cutter | 50.3 % (50.0–50.6) | 8.76 | |

The table by tenth, every personality:

| | vs its own `ref@master` | Hands (`master`) | Tantos/hand | Accepts (arena) |
|---|---|---|---|---|
| El Calculador | 50.4 % (50.1–50.7) | 8.76 (8.74) | 7.89 | 9.9 % |
| El Prudente | 49.9 % (49.6–50.3) | 8.73 (8.73) | 7.94 | 8.3 % |
| La Temeraria | 50.2 % (50.0–50.4) | 8.71 (8.69) | 7.92 | 13.3 % |
| El Farolero | 50.5 % (50.2–50.8) | 8.62 (8.60) | 8.00 | 12.9 % |
| To 30, El Calculador | 50.1 % (49.8–50.5) | 6.47 (6.45) | | |
| vs `HeuristicBot` | 65.2 % (64.6–65.9), `master` 65.2 % (64.5–65.8) | | | |

Matches don't get shorter with any variant (+0.00–0.02 hands); with the
tenth table 45.9 % of El Calculador's mirror matches end in an órdago
(47.8 %).

**Why so little.** The filter only acts in hands with a round of discards:
11 % of El Calculador's hands (from 4 % for La Temeraria to 17 % for El
Prudente), while #138's reaches any lance after the first paso or envite.
A third less error at the grande in a tenth of the hands is about −0.006 over all grande decisions, smaller than
#138's −0.009, and #138 moved the win rate by 2.4 points.

### Cost

`just arena strategic ref@master` on the M4, the strategic side not cached:
150 s for the control, 129–152 s for the variants. No measurable cost: few
hands reject deals. The hand-by-hand table keeps 12 %, 24 % and 47 % of
random hands after asking for 2, 3 and 4, and 7 % after asking for 1, which
1.5 % of the hands see.

## Bots, not people

The bots' discards come from `StrategicBot` trying the 15 ways on the same
deals, and every table here was learned from those discards: the filter
learns the bots' habits. Against a person it reads their discards as a bot's:

- A person who keeps three small cards for the chica and asks for 1, or a
  pair of fours and asks for 2, is dealt hands with figures; the bot will
  think them stronger at the grande and weaker at the chica than they are.
  People keep low cards for the chica and pairs far more often than the
  bots (who keep a pair of aces 18 % of the time and almost no other pair).
- Asking for 4 tells little in either case.
- So the gain measured here is an upper bound for play against people, and
  the filter could misread a player who discards for the chica. Nothing
  here was measured against people. The tables never reject a hand
  outright (the tenth table keeps at least 9 % of the hands of any tenth
  but one), which leaves some room for that, as #138's probabilities do.

## Recommendation

**No change now.** The best variant (table by tenth of the grande) gives
better estimates in four lances of five and wins 50.1–50.5 % against
`master` for three personalities and to 30, but El Prudente's 49.9 %
(49.6–50.3) misses the issue's «≥ 50 % for every personality», the gain is
within what #134 and #136 were closed with, and it costs a learned table of
40 numbers plus a known harm to the juego estimate. Close #139 with these
numbers and note in #159 (the bots give mus a third as often as people)
that the discards become worth reading once the bots give mus more: the
error at the grande after a discard is the biggest gap left in the
estimates, and it grows with every round of mus.

If the owner prefers to take the gain: **the table by tenth of the grande**
(4 × 10 keep-probabilities learned from the mirror matches, built per rule
set of kings), not the issue's heuristic rule, which loses (49.7 %).

## Open decisions for the owner

1. **No change** (close #139, finding in #159), **or the table by tenth**
   (+0.4 points for El Calculador, El Prudente even)?
2. If the table: accept a learned table of 40 numbers in the code (two, one
   per kings rule set), refitted when the bots' discards change, as
   `matchChance` is?
3. The issue's unit test («after a rival asked for 1, `winChance(pares)`
   with a pair is lower than after 4») holds for the data (pares 83 %
   against 61 %), but the recommended variant reads only the grande. Replace
   it with «after a rival asked for 2 or 3, `winChance(grande)` with a king,
   a caballo and two small cards is lower than after 4 or no discard»?
4. Reading the discards of every round instead of the last: not
   recommended (0.07 % of hands).

## Done criteria (from the issue, for phase 2 if a variant is chosen)

- Unit test of the canonical decision above (3).
- Squared error of the estimate lower than `master`'s in the lances it
  reads; the juego's rise named in the PR.
- ≥ 50 % against `ref@master` to 40 and to 30, every personality ≥ 50 %
  against its own; against `HeuristicBot` within or above 64.5–65.8 %.
- The personality orderings of `strategic_bot_test.dart` and each beating
  `RandomBot`.
- Mirror hands per match not below `master`'s (8.74 / 8.73 / 8.69 / 8.60,
  6.45 to 30) by more than 0.05.
- `just drift` passes or `matchChance` is refitted; the pins re-recorded as
  a bot change; `docs/ROADMAP.md` updated with the measurements.

If no change: `docs/ROADMAP.md` gets a decision «#139 measured and closed
without a change», as #134, #136 and #137, and this spec stays on the
branch as their drafts do.
