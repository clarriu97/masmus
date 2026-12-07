Status: implemented

# Where the tantos come from, and longer matches (#157)

## Objective

Mirror matches of `StrategicBot` to 40 last 8.35 hands, and the owner finds
matches of about 8 hands far too short. #157 asks why they last what they
last before changing anything: where the tantos of a hand come from, how
matches end, what real play looks like where it can be compared, and what a
change would cost in strength. The owner's call: tune by what looks wrong in
the measurements, and change it later if players complain.

**Findings in one paragraph.** The engine counts right. The rules alone
bound a match: with nobody ever betting or giving mus, a match to 40 lasts
11.7 hands. Bots add about 2.1 tantos a hand to the 6.2 the cards give en
paso, mostly through accepted envites. Órdagos do not cut matches short:
bots that never throw one play the same 8.35 hands. Against Ludoteka's
rated games, the tantos split by lance the same way, but people give mus
three times as often and decide far more juegos by an órdago. The one change
that lengthens matches without losing is answering envites more carefully:
`betSignal` 0.12 → 0.18 gives 8.70 hands to 40 (6.45 to 30) and wins 50.6 %
against the bot in `master` on the same deals.

## How it was measured

All through `tool/eval.dart`, El Calculador unless said, 20,000 matches per
run, seeds from 0; arena win rates with the 95 % interval of the 10,000
duplicate pairs (#151). The breakdown comes from a prototype probe in
`MirrorTally` (counters per lance, per envite, per mus and per accepted
órdago); it is not committed. Phase 2 turns the parts worth keeping into the
mirror report (see Changes). The engine check used two throwaway scripts,
not committed either.

## The breakdown, `master` (812d0af)

### Hands per match

| | To 40 | To 30 |
|---|---|---|
| Mean | 8.35 | 6.20 |
| 10 / 25 / 50 / 75 / 90 % | 6 / 7 / 8 / 9 / 10 | 5 / 5 / 6 / 7 / 8 |
| Ended by the count | 57.3 % | 56.3 % |
| Ended by an accepted órdago | 42.7 % | 43.7 % |
| Ended by a «no quiero» | 0.0 % | 0.0 % |

To 40, the distribution: 5 hands 2.2 %, 6 7.5 %, 7 17.5 %, 8 24.8 %, 9
25.6 %, 10 16.2 %, 11 5.0 %, 12 0.7 %. Matches ended by an órdago end at
hand 8.2 on average (6–10 for 82 % of them), with the leading pair at 30–34
(46 %) or 35–39 (50 %); the órdago comes at grande 40 %, chica 27 %, pares
21 %, juego 7 %, punto 5 %.

The personalities differ little (to 40): El Prudente 8.44 hands (35.8 %
ended by an órdago), El Calculador 8.35 (42.7 %), La Temeraria 8.17
(49.6 %), El Farolero 8.08 (45.1 %); 8.2–8.5 tantos a hand for all.

### Tantos per hand by source

Hands without an accepted órdago, to 40: **8.27 tantos a hand** between both
pairs (8.60 in the first hand, 8.22 after), 6.47 of them to the pair that
scores more. To 30: 8.16.

| Lance | En paso | Querido | «No quiero» | Pares, juego, punto | Total | How it closes |
|---|---|---|---|---|---|---|
| Grande | 0.17 | 0.58 | 0.65 | — | 1.39 | en paso 16.5 %, querido 19.8 %, no querido 61.6 %, órdago 2.0 % |
| Chica | 0.27 | 0.38 | 0.59 | — | 1.25 | en paso 26.5 %, querido 15.0 %, no querido 57.0 %, órdago 1.4 % |
| Pares | — | 0.42 | 0.40 | 1.94 | 2.77 | sin disputa 27.9 %, en paso 12.6 %, querido 16.9 %, no querido 39.4 %, nobody 2.1 % |
| Juego | — | 0.09 | 0.13 | 2.31 | 2.53 | sin disputa 68.3 %, en paso 9.9 %, querido 5.8 %, no querido 15.6 % |
| Punto | — | 0.09 | 0.09 | 0.14 | 0.32 | en paso 15.2 %, querido 23.9 %, no querido 59.0 % (when played) |
| **All** | 0.44 | 1.56 | 1.86 | 4.39 | **8.27** | |

- **Envites** (per hand): grande opened 0.68 and raised 0.10, chica 0.59 /
  0.06, pares 0.47 / 0.05, juego 0.14 / 0.00, punto 0.10 / 0.01. Every
  envite and every raise is of 2 (#141 is about sizing them); accepted
  stakes average 2.6–2.8 (2 in about 78 % of them, 4 in 13 %, 6 in 8 %).
- **Mus**: 0.11 rounds of discards a hand (88.6 % none, 11.3 % one, 0.1 %
  two), the same in the first hand's mus corrido and later.
- **Accepted órdagos**: the thrower wins 50.3 % (grande 46 %, chica 46 %,
  pares 46 %, punto 56 %, **juego 97 %**); with a lead of 10 or more, the
  leader wins 90.8 %.

### What the rules give without the bots

Each hand dealt and played with nobody giving mus and every lance en paso,
200,000 hands: the engine gives 6.168 tantos a hand (grande 1, chica 1,
pares 1.863, juego 2.058, punto 0.247). An independent Monte Carlo written
from `docs/RULES.md` (R-BAR, R-LAN, R-REC) gives 6.175 (pares 1.867, juego
2.060, punto 0.247), and with 4 reyes 4.950 against 4.956. **Short matches
are not a counting bug.**

Played to the end that way, a match to 40 lasts **11.69 hands** (10–13 for
69 %) and to 30 8.69. That is the ceiling of what the bots' play can reach
without changing the rules: no betting, no mus, no órdagos.

### What inflates the tantos

Against those 6.17 tantos, the bots' 8.27 add about 2.1:

- **Accepted envites, about 1.2**: what a querido stake pays above en paso
  (grande 0.38, chica 0.23, pares 0.42, juego 0.09, punto 0.09).
- **«No quiero» in pares, juego and punto, about 0.6**: it pays 1 at once on
  top of the combinations the count gives anyway. At grande and chica a
  «no quiero» pays the 1 tanto en paso would, so the 60 % of envites refused
  there change who scores, not how much.
- **Discards, about 0.3**: hands after mus have more pares (1.94 against
  1.86) and juego (2.31 against 2.06).

### Órdagos don't cut matches short

A prototype that never throws an órdago (nor raises to one) plays **8.36
hands** against 8.35: the matches an órdago ends were a hand or two from
the end anyway, with the leader at 30 or more. It loses 48.7 % (48.4–49.0)
against `master`. Fewer órdagos is not a lever for length.

## Comparison with real play

Ludoteka publishes statistics of the rated games of the last two months for
8 reyes in pairs
([estadísticas](https://www.ludoteka.com/juegos/mus/mus-8-reyes/estadisticas?lang=es));
the figures below were read from the data behind its charts on 2026-12-05.

| | Ludoteka | Bots (`master`) |
|---|---|---|
| Mus per hand | 0.34 (none 71.9 %, one 22.8 %, two 4.6 %, three+ 0.7 %) | 0.11 (none 88.6 %, one 11.3 %) |
| Juegos decided by an órdago | **86.2 %** (13.8 % by points) | 42.7 % |
| Órdagos by lance: grande / chica / pares / juego / punto | 36.1 / 15.3 / 28.2 / 16.1 / 4.3 % | 35.9 / 31.2 / 20.4 / 7.7 / 4.8 % (thrown) |
| Tantos by lance: grande / chica / pares / juego / punto | 15.9 / 13.3 / 34.4 / 34.3 / 2.2 % | 16.8 / 15.1 / 33.5 / 30.6 / 3.9 % |
| Accepted órdago won by the thrower | 20.7–33.3 % by lance | 46–56 % (juego 97 %) |
| Órdago won by a pair 10 or more ahead | 78.9–86.3 % by lance | 90.8 % |
| Length of a game | 14.6–16.5 min by pace | — |

What this can tell and what not:

- **Sample and target unknown.** The page gives neither the number of games
  nor whether they are to 30 or 40; online players with timers, not a bar.
  The comparisons are of shape, not of level.
- **Hands per game can't be read from it.** Only minutes are published;
  without the time of a hand, 15 minutes could be 6 hands or 12.
- **Where the tantos go matches well**: the split by lance is within 2–4
  points everywhere. The bots don't over-bet one lance.
- **Real players end far more juegos with an órdago** (86 % against 43 %),
  and lose most accepted órdagos they throw. The órdago share is no argument
  for longer matches: if anything, people órdago more.
- **People give mus three times as often.** More mus means better hands and
  more tantos (see the candidates): it would make matches shorter, not
  longer.
- **Bots órdago at chica twice as often as people, and at juego half as
  often**; and an accepted órdago at juego is won by its thrower 97 % of the
  time, which suggests the bots accept juego órdagos they can't win. Neither
  touches length; noted as follow-ups.

## Candidates, measured

Each a one-constant prototype of `StrategicBot`, against `ref@master` on the
same deals (10,000 pairs, to 40 unless said) and in mirror matches (20,000).

| Prototype | vs `ref@master` | Hands (mirror) | Tantos/hand | vs `HeuristicBot` |
|---|---|---|---|---|
| `master` | — | 8.35 | 8.27 | 65.4 % (64.8–66.0) |
| `betSignal` 0.16 | 50.4 % (50.1–50.7) | 8.58 | 8.06 | |
| **`betSignal` 0.18** | **50.6 % (50.3–51.0)** | **8.70** | **7.95** | **64.9 % (64.3–65.6)** |
| `betSignal` 0.20 | 50.4 % (50.1–50.8) | 8.78 | 7.87 | 64.7 % (64.0–65.3) |
| `betSignal` 0.22 | 50.1 % (49.7–50.5) | 8.85 | 7.81 | |
| `betSignal` 0.25 | 49.5 % (49.1–49.8) | 8.96 | 7.71 | |
| `cutAt` 1.0 (more mus: 0.26 a hand) | 48.7 % (48.1–49.2) | 7.68 | 8.94 | |
| No órdagos | 48.7 % (48.4–49.0) | 8.36 | 8.25 | |

To 30: `betSignal` 0.18 wins 50.4 % (50.1–50.7) and plays 6.45 hands
against 6.20; 0.20 wins 50.1 % (49.8–50.5) and plays 6.50.

**`betSignal`** is what a rival's envite tells about its hand: answering, a
bot lowers its read by it for each envite of theirs in the lance. At 0.12
the bots accept too much, as #103 had found (a read of 0.45 wins about 11 %
of the time). At 0.18 they accept fewer envites (grande querido 19.8 % →
16.5 %, pares 16.9 % → 14.2 %), refused envites pay 1 instead of 2–6, and
the hand gives 0.3 tantos less. It doesn't touch openings, the
órdago rules of #132, #133 and #135, nor mus and discards. Matches end by an
órdago about as often (43.9 % against 42.7 %), and the accepted órdagos are
won by the same sides (thrower 50.7 % against 50.3 %, a leader by 10 or
more 90.0 % against 90.8 %).

## Recommendation

Change `StrategicBot.betSignal` from 0.12 to 0.18: **+0.35 hands to 40
(+4 %), +0.25 to 30, the best of the sweep against `master` on the same
deals, and within the interval of `master` against `HeuristicBot`.** 0.20
lengthens a little more (8.78) and is as strong against `master`, but its
interval against `HeuristicBot` sits a little lower. Beyond 0.22 it starts
losing.

Be clear about the size: matches go from about 8 hands to about 9. Nothing
the bots do within the rules gets near 12; doubling the length would need
another target or juegos (vacas, R-FIN-5 already offers the best of three
or five), not the bots.

## Changes (phase 2, after approval)

1. `StrategicBot.betSignal` 0.12 → 0.18, with a test of a canonical answer
   that changes with it, and its doc comment saying what the constant is
   measured against.
2. The breakdown in the mirror report (`just mirror`, `lib/bots/mirror.dart`,
   `tool/eval/report.dart`): hands per match by quantile, tantos per hand by
   lance and source, envites opened and raised per lance, mus per hand, and
   accepted órdagos won by the thrower. Typed tallies, merged and serialized
   like the rest, tested in `test/bots/mirror_test.dart`, including that
   the sources add up to the scores.
3. `just bot-issue` against `master`; refit `matchChance` if `just drift`
   fails; re-record `decisions_pin_test.dart` and `results_pin_test.dart`
   (the bot's answers move); `just simulate`.
4. `docs/ROADMAP.md`: the M6 row, a decision for #157 with these
   measurements, and #134 measured and closed without a change.
   `docs/bot-evaluation.md` points to the breakdown.

## Success criteria

- `betSignal` 0.18 wins at least 50 % against `ref@master` on the same deals
  to 40 and to 30, and against `HeuristicBot` within the interval of
  `master` (64.8–66.0 %), measured by `just bot-issue`.
- Mirror matches to 40 last at least 8.6 hands, to 30 at least 6.4.
- `just mirror` prints the breakdown, reproducible for the same seeds on
  any number of workers; `tool/ci.sh` green; `just drift` passes after any
  refit.

## Boundaries

- Always: measurements through `tool/eval.dart`, 20,000 matches, one at a
  time; tests first; pins re-recorded only because decisions move, said in
  the PR.
- Ask first: any other constant or rule of the bot; changing the rules
  (target, vacas).
- Never: tune against the pins or the drift test instead of measuring; ship
  a change that loses to `ref@master` on the same deals.

## Out of scope (follow-ups)

- **Accepting juego órdagos the thrower wins 97 % of the time**: likely
  exploitable; #158.
- **Mus three times rarer than people give it**: more mus loses (48.7 %)
  and shortens matches as a one-constant change; realism of the mus needs
  its own look: #159.
- **Envite sizes** (#141): every envite is 2. Bigger accepted envites would
  shorten matches; worth measuring with that in mind.
- **Órdagos by lance** (too many at chica, too few at juego against
  Ludoteka).

## Decisions of the owner

1. Ship it: `betSignal` 0.18, not 0.20.
2. The breakdown stays in `just mirror`.
3. The two follow-ups are issues of M6: #158 (juego órdagos) and #159
   (mus).

## Implemented

Measured with the implementation (`just bot-issue`, 20,000 matches a run,
`matchChance` refitted): 50.7 % (50.4–51.1) against `ref@master` to 40,
50.4 % (50.1–50.7) to 30, 65.0 % (64.4–65.6) against `HeuristicBot`; mirror
matches of 8.70 hands to 40 and 6.44 to 30. The refit: 40, a 0.721, m
0.113; 30, a 0.705, m 0.099. The strict drift check passes at 40 and fails
at 30 at deciles 0 and 9 by 0.001 beyond its tolerance, with a second refit
inside the intervals: the logistic form misses the tails to 30, as after
#132. Every pinned decision and both pinned measurements were re-recorded.
