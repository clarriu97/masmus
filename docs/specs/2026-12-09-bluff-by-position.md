Status: implemented

# Bluffing depends on position (#140)

## Objective

Opening a lance with a read below 0.35, `StrategicBot` bluffs an envite of
2 with probability `bluffing · 0.22`, cut when a rival cut the mus
(`_againstACut`). Where it sits in the lance doesn't count: the mano with
three players still to speak bluffs as often as the postre after three
pasos.

#140 asks for more bluffs when everyone speaking before has passed and
fewer as mano with everyone still to speak, the personalities keeping their
order through `bluffing`. #138 came first, so that rival bots read a paso as
weakness and an earlier envite as strength, and a bluff isn't free.

**Findings in one paragraph.** On today's bots a bluff after everyone
passed is already cheap and believable: the rivals who passed refuse 84–94 %
of them, and each earns about +1.6 tantos against passing; the mano's
bluffs are accepted two times in three. The bot's own read already rises
after pasos, since #138, but stays below what happens (a hand in the 7th
tenth after three pasos reads 0.83 and has the best hand at the table 95 %
of the time). Bluffing more with every paso before (×2, ×3, ×4) wins
50.3–51.1 % against `master` for every personality but El Farolero, who
reaches 52.8 % but then bluffs almost always after three pasos and loses to
a rival who always accepts that envite. Capping the bluff chance at 0.35
keeps him 51.4 % and not exploitable that way. Bluffing less as mano loses
(49.7–49.9 %). No variant shortens matches by more than 0.03 hands, except
the uncapped one for El Farolero (−0.05).

## How it was measured

All through `tool/eval.dart`, 20,000 matches per run, seeds from 0; arena
win rates with the 95 % interval of the 10,000 duplicate pairs (#151),
each personality against its own `ref@master` (`258cf42`, after #138). A
prototype probe in `MirrorTally`, not committed, on mirror matches of each
personality from `master`:

- **Position**: every opening decision of a lance (no envite yet on the
  table), by the pasos said before it in the lance and the players still to
  speak after it. In grande, chica and punto: `b0a3` is the mano, `b3a0` the
  postre after three pasos. In pares and juego only the players who have
  them speak, so the positions are shorter (`b0a1`, `b1a0`…).
- **Bluff**, as the issue and the arena define it: an envite opening the
  lance without the best hand at the table for that lance (the bettor's
  pair, partner included). It includes the bot's random bluffs and its
  value bets that turn out second best.
- **Answer** to it: refused, accepted, or raised (any raise or órdago before
  the lance closed); and **what it earns**: the bettor's pair's tantos of
  the lance minus the rivals', envite and pares or juego included, minus the
  same with the lance en paso. For the last speaker this is exact; for
  anyone else it assumes the players after would have passed too.
- **Read**: at every opening decision, `winChance` (80 samples, own random
  stream, so decisions don't move) by tenth of the bettor's hand in the
  lance, against how often its pair really had the best hand.

## Bluffs by position today

Mirror matches of `master` (all lances together; grande and chica carry
most openings). Per position: envites per opening / bluffs per opening /
share of bluffs refused.

| | Mano (`b0a3`) | 2nd (`b1a2`) | 3rd (`b2a1`) | Postre after 3 pasos (`b3a0`) |
|---|---|---|---|---|
| El Prudente | 38 % / 7.0 % / 19 % | 45 % / 2.0 % / 78 % | 21 % / 2.4 % / 86 % | 32 % / 4.3 % / 94 % |
| El Calculador | 38 % / 8.2 % / 20 % | 46 % / 2.9 % / 78 % | 25 % / 4.2 % / 78 % | 36 % / 5.8 % / 87 % |
| La Temeraria | 40 % / 9.6 % / 17 % | 49 % / 4.2 % / 71 % | 30 % / 5.8 % / 69 % | 41 % / 7.4 % / 78 % |
| El Farolero | 44 % / 13.0 % / 25 % | 50 % / 6.0 % / 78 % | 34 % / 9.5 % / 75 % | 44 % / 10.9 % / 84 % |

What a bluff earns against passing, in tantos (El Calculador; the others
alike):

| Position | Refused / accepted / raised | Earns per bluff | By answer |
|---|---|---|---|
| Mano (`b0a3`) | 20 / 66 / 14 % | −0.55 | +2.2 / −1.1 / −2.0 |
| 2nd (`b1a2`) | 78 / 20 / 2 % | +1.32 | +2.0 / −1.0 / −2.3 |
| 3rd (`b2a1`) | 78 / 21 / 1 % | +1.37 | +2.1 / −1.1 / −1.4 |
| Postre after 3 pasos (`b3a0`) | 87 / 13 / 0 % | +1.63 | +2.0 / −1.0 / — |
| Pares or juego, last after pasos (`b1a0`, `b2a0`) | 67–74 / 26–33 / 0 % | +1.1 to +1.5 | |

So the premise holds, and more strongly than the issue says:

- **After three pasos a bluff is cheaper and more believable.** The rivals
  who passed hold weak hands (#138 deals them so, and so it is) and refuse
  nearly every envite; nobody is left to speak, so it is never raised.
- **As mano a "bluff" mostly loses**, but that is the second-best value
  bets: the mano's own random bluffs, measured by taking them away (below),
  earn about +0.2 tantos each. Three players still to speak, with the
  whole range of hands, accept or raise four bluffs in five.
- **The read already counts part of the position.** Mean `winChance`
  against the real share of best hands, by tenth of the bettor's hand
  (El Calculador, all lances):

  | Tenth | Mano | 2nd | 3rd | Postre after 3 pasos |
  |---|---|---|---|---|
  | 0–3 | 0.33–0.36 / 0.33–0.35 | 0.42–0.45 / 0.53–0.55 | 0.21–0.25 / 0.32–0.35 | 0.28–0.33 / 0.30–0.34 |
  | 5 | 0.44 / 0.43 | 0.53 / 0.66 | 0.40 / 0.56 | 0.51 / 0.61 |
  | 6 | 0.52 / 0.50 | 0.62 / 0.74 | 0.52 / 0.70 | 0.65 / 0.78 |
  | 7 | 0.65 / 0.62 | 0.74 / 0.90 | 0.69 / 0.88 | 0.83 / 0.95 |
  | 8 | 0.79 / 0.79 | 0.87 / 0.98 | 0.82 / 0.97 | 0.95 / 1.00 |

  The mano's read is right; after pasos it rises (0.65 → 0.83 at the 7th
  tenth) but stays 0.1–0.2 below what happens. With a weak hand, where the
  bluff decision is taken (read < 0.35), it is about right: there the
  bluff doesn't win because the bot's hand is better, it wins because the
  rivals fold. The read can't say that; only the position does.

## Variants

The bluff chance is multiplied by a factor of the position, everything
else unchanged (the read < 0.35 condition, `_againstACut`, the envite of 2):

- **Linear (a)**, the issue's idea: 1 + k·(pasos before − players after).
- **Rise after everyone passed (b)**: ×r for the last speaker after pasos.
- **Rise with every paso before (b')**: ×(1 + k·pasos before).
- **Cut as mano (c)**: ×r for the first to speak with players after.
- **Cap**: the chance never above a ceiling, so that no personality bluffs
  every time.

The personalities keep their order: the factor multiplies `bluffing`, and
the cap only binds for El Farolero (0.209·4 = 0.84 → 0.35; La Temeraria's
0.088·4 = 0.352 grazes it).

### On El Calculador

Mirror hands per match to 40, `master` 8.74.

| Variant | vs `ref@master` | Hands |
|---|---|---|
| (a) k 0.25 (mano ×0.25, postre ×1.75) | 50.0 % (49.8–50.3) | 8.77 |
| (a) k 0.4 (mano ×0, postre ×2.2) | 50.0 % (49.7–50.3) | 8.77 |
| (b) ×2 | 50.3 % (50.2–50.4) | 8.74 |
| (b) ×3 | 50.5 % (50.4–50.7) | 8.73 |
| (b) ×5 | 50.8 % (50.6–51.1) | 8.73 |
| (b') k 0.5 (×1.5, ×2, ×2.5) | 50.6 % (50.4–50.8) | 8.73 |
| **(b') k 1 (×2, ×3, ×4)** | **51.1 % (50.8–51.4)** | 8.72 |
| (c) ×0.5 | 49.9 % (49.7–50.1) | 8.77 |
| (c) ×0 | 49.7 % (49.5–50.0) | 8.78 |
| (b) ×2 and (c) ×0.5 | 50.2 % (50.0–50.4) | 8.76 |

The more the bot bluffs after pasos, the more it wins, and matches barely
move. Bluffing less as mano loses, alone or with a rise: the mano's random
bluffs earn their keep (about +0.2 tantos each, by the difference between
`master` and (c) ×0), and fewer envites make matches a little longer. The
linear (a) gives with one hand what it takes with the other.

Why the rise keeps paying: in (b') each extra bluff after pasos earns +1.5
to +2.2 tantos against passing (El Calculador; +1.4 to +1.7 El Farolero),
and the rivals refuse it as often as before (postre after three pasos 87 →
89 %). The bots answer from their own hand and `betSignal`; nothing in them
notices that an envite after three pasos is more often a bluff.

### Every personality

| | (b) ×5 | (b') k 1 | **(b') k 1, cap 0.35** | (b') k 1, cap 0.5 |
|---|---|---|---|---|
| El Calculador | 50.8 % (50.6–51.1) | 51.1 % (50.8–51.4) | **51.1 % (50.8–51.4)** | 51.1 % (50.8–51.4) |
| El Prudente | 50.1 % (50.0–50.2) | 50.3 % (50.1–50.5) | **50.3 % (50.1–50.5)** | 50.3 % (50.1–50.5) |
| La Temeraria | 50.4 % (50.2–50.6) | 50.9 % (50.6–51.2) | **50.9 % (50.6–51.2)** | 50.9 % (50.6–51.2) |
| El Farolero | 52.1 % (51.7–52.4) | 52.8 % (52.4–53.2) | **51.4 % (51.1–51.7)** | 52.0 % (51.6–52.3) |
| To 30, El Calculador | 50.6 % (50.4–50.7) | 50.8 % (50.6–51.1) | **50.8 % (50.6–51.1)** | 50.8 % (50.6–51.1) |
| To 30, El Prudente | 50.1 % (50.0–50.2) | 50.2 % (50.1–50.4) | **50.2 % (50.1–50.4)** | 50.2 % (50.1–50.4) |
| To 30, La Temeraria | 50.4 % (50.2–50.6) | 50.8 % (50.6–51.1) | **50.8 % (50.6–51.1)** | 50.8 % (50.6–51.1) |
| To 30, El Farolero | 51.8 % (51.5–52.1) | 52.8 % (52.4–53.1) | **51.3 % (51.1–51.6)** | 52.2 % (51.9–52.6) |
| vs `HeuristicBot` (`master` 65.2 %, 64.5–65.8) | 66.1 % (65.5–66.8) | 66.3 % (65.7–67.0) | **66.3 % (65.7–67.0)** | 66.3 % (65.7–67.0) |

Mirror hands per match (`master`: El Calculador 8.74, El Prudente 8.73,
La Temeraria 8.69, El Farolero 8.60; to 30, 6.45):

| | (b) ×5 | (b') k 1 | **(b') k 1, cap 0.35** | (b') k 1, cap 0.5 |
|---|---|---|---|---|
| El Calculador | 8.73 | 8.72 | **8.72** | 8.72 |
| El Prudente | 8.72 | 8.73 | **8.73** | 8.73 |
| La Temeraria | 8.67 | 8.66 | **8.66** | 8.66 |
| El Farolero | 8.54 | 8.55 | **8.59** | 8.56 |
| To 30, El Calculador | 6.44 | 6.44 | **6.44** | 6.44 |

Tantos a hand barely move (El Calculador 7.90 → 7.91, El Farolero 8.01 →
8.03 with the cap); matches end by an accepted órdago as often as before.
Bluffs per opening with the cap, mano / 2nd / 3rd / postre after three
pasos: El Calculador 8.2 / 3.6 / 8.0 / 9.5 % (`master` 8.2 / 2.9 / 4.2 /
5.8 %), El Farolero 12.9 / 8.3 / 14.2 / 14.5 % (13.0 / 6.0 / 9.5 /
10.9 %). In the arena, bets without the best hand go from 16.0 % to 17.1 %
(El Calculador), 13.7 % to 14.1 % (El Prudente), 18.6 % to 19.7 % (La
Temeraria) and 22.6 % to 23.8 % (El Farolero): the order holds.

### Exploitability

Two prototype rivals, each a `StrategicBot` of the same personality that,
facing the opening envite of the last speaker after everyone before passed,
**always accepts** it, or **always refuses** it; any other decision is the
bot's. The variant against each, 20,000 matches (the share is the
variant's):

| | `master` | (b) ×5 | (b') k 1 | **(b') k 1, cap 0.35** | (b') k 1, cap 0.5 |
|---|---|---|---|---|---|
| El Calculador vs always accepts | 51.5 % (51.1–51.8) | 50.3 % (49.9–50.7) | 50.7 % (50.3–51.1) | **50.7 % (50.3–51.1)** | 50.7 % (50.3–51.1) |
| El Calculador vs always refuses | 50.5 % (50.2–50.9) | 50.4 % (50.1–50.8) | 50.3 % (49.9–50.6) | **50.3 % (49.9–50.6)** | 50.3 % (49.9–50.6) |
| El Farolero vs always accepts | 50.5 % (50.1–50.9) | **47.7 % (47.2–48.1)** | **49.3 % (48.9–49.7)** | **49.9 % (49.5–50.3)** | 49.6 % (49.2–50.0) |
| El Farolero vs always refuses | 50.6 % (50.2–51.0) | 51.0 % (50.6–51.4) | 50.7 % (50.3–51.1) | **50.7 % (50.4–51.1)** | 50.9 % (50.5–51.3) |

- **Always refusing** never pays: the bot takes the tanto of every refusal
  and the rival gives up its good hands too.
- **Always accepting** is the risk. On `master` it loses (the bot's envite
  after pasos is mostly a value bet). Without a cap, El Farolero bluffs
  every time three passed (0.209·5 ≥ 1) and the rival who always calls
  beats him 52.3 %; with k 1 he bluffs 84 % of those chances and the caller
  still wins 50.7 %. With the cap at 0.35 the caller is even (50.1 %), and
  El Calculador still beats it (50.7 %): calling every such envite costs
  about as much as the bluffs it catches.

## What it means against a person

A person isn't a bot that ignores how often an envite after three pasos is
a bluff: someone who plays the app for a while will notice. The bots will
bet after three pasos about as often as now plus a little (El Calculador
36 → 41 % of those openings; El Farolero 44 → 50 %), and a bluff among
them goes from one in six to one in four (El Calculador), or from one in
four to nearly one in three (El Farolero). That is what Mus players do:
«pasar y envidar de postre» is
the classic steal, and calling it every time is the classic answer. The cap
is what makes calling every time not a winning strategy against any
personality, so a person who learns the pattern gains nothing simple from
it. Nothing here was measured against people; the arena's rivals are bots.

## Recommendation

**(b') k 1 with a cap of 0.35**: the bluff chance is multiplied by
(1 + pasos said before in the lance), ×2 after one paso, ×3 after two, ×4
after three, and never goes above 0.35. Nothing changes as mano or for
anyone first to speak.

- 50.3–51.4 % against `master` for every personality, 50.2–51.3 % to 30,
  66.3 % against `HeuristicBot` (65.2 % `master`).
- Matches as long as now: −0.02 hands at most for El Calculador and to 30,
  −0.03 La Temeraria, −0.01 El Farolero.
- Not beaten by a rival who always calls, or always refuses, the last
  speaker's envite after pasos.

The issue's second half, fewer bluffs as mano, is **not recommended**: it
loses for every setting measured (49.7–49.9 %), since the mano's random
bluffs earn their keep.

## Decisions (the owner, 2026-12-09)

1. **The variant**: (b') k 1 with the cap: the bluff chance times
   (1 + pasos said before in the lance), never above `bluffCap`.
2. **The mano is left alone**, against the issue's text: fewer mano bluffs
   lose for every setting measured. The done criterion «bluffs more as
   postre after three pasos than as mano» holds with the rise alone.
3. **The cap at 0.35**, not 0.5 or none.

## Canonical decisions for the unit tests

In `test/bots/strategic_bot_test.dart`, hands built from explicit cards, a
stacked log, many seeds (as the test of bluffs against a cut does):

1. **The issue's statistical test**: the same bot with the same weak hand
   (read below 0.35) bluffs at the grande more often as postre after three
   pasos than as mano with everyone to speak; over 400 seeds, El
   Calculador at least twice as often.
2. **Every paso before counts**: at the pares, with a pair of fours
   against two rivals with pares and a partner without them, a bot bluffs
   more second after one paso than first, and more last after two. At the
   grande a weak hand's read moves with the position (the partner's paso
   lifts it to about 0.35), so the pares, where it stays near 0, isolate
   the factor.
3. **The cap**: El Farolero in that pares, last after two pasos, bluffs
   about 35 % of the time (between 25 % and 45 % over 400 seeds), not
   every time.
4. **The order holds**: after three pasos, El Prudente < El Calculador <
   La Temeraria ≤ El Farolero.
5. **As mano nothing changes**: the existing test of bluffs against a cut
   (seat 0, mano) keeps its numbers.

## Must not regress

Over 20,000 matches, same deals, `just bot-issue` against `master`:

- ≥ 50 % against `ref@master` to 40 and to 30; every personality ≥ 50 %
  against its own `ref@master`.
- ≥ 65 % against `HeuristicBot`, within or above `master`'s interval.
- The personality orderings of `strategic_bot_test.dart` and each beating
  `RandomBot`.
- Mirror hands per match: El Calculador ≥ 8.70 to 40 and ≥ 6.42 to 30; no
  personality shorter than `master` by more than 0.05.
- `just drift` passes, or `matchChance` is refitted; the pins re-recorded
  as a bot change.

## Changes (phase 2, after approval)

1. `StrategicBot._open`: the bluff chance times (1 + pasos before in the
   lance), at most `bluffCap` 0.35; both named and documented.
2. Tests first, as above.
3. `just bot-issue`; `just drift` and a refit of `matchChance` if it
   fails; re-record `decisions_pin_test.dart` and `results_pin_test.dart`;
   `just simulate`.
4. The arena's bluff share by position, as the issue asks: a line in the
   mirror report with the bluffs per opening of the first and the last to
   speak.
5. `docs/ROADMAP.md`: a decision for #140 with these measurements, the M6
   row, and #139, measured and closed without a change.

## Results (phase 2)

The built change plays exactly the prototype's matches: every number below
repeats phase 1's for the same seeds. 20,000 matches each, same deals,
against `ref@master` (`258cf42`):

| | To 40 | To 30 | Mirror hands to 40 (`master`) |
|---|---|---|---|
| El Calculador | 51.1 % (50.8–51.4) | 50.8 % (50.6–51.1) | 8.72 (8.74) |
| El Prudente | 50.3 % (50.1–50.5) | 50.2 % (50.1–50.4) | 8.73 (8.73) |
| La Temeraria | 50.9 % (50.6–51.2) | 50.8 % (50.6–51.1) | 8.66 (8.69) |
| El Farolero | 51.4 % (51.1–51.7) | 51.3 % (51.1–51.6) | 8.59 (8.60) |

- Against `HeuristicBot` 66.3 % (65.7–67.0); `master` 65.2 % (64.5–65.8).
- El Calculador's mirror to 30: 6.44 hands (6.45).
- Exploit rivals, against the last speaker's envite after pasos: El
  Calculador wins 50.7 % (50.3–51.1) against one who always calls and
  50.3 % (49.9–50.6) against one who always refuses; El Farolero 49.9 %
  (49.5–50.3) and 50.7 % (50.4–51.1).
- Bluffs by opener (El Calculador, mirror to 40): the last after pasos
  bets in 52.2 % of its turns and bluffs in 8.4 %, against 48.5 % and
  5.8 % in `master`; the first to speak is unchanged, 51.0 % and 10.6 %.
  Bluffs here are bets without the best hand at the table, value bets
  with the second best included.
- `matchChance`: refitted on 20,000 matches, a 0.719 (0.712–0.725), m 0.094
  (0.050–0.138) to 40 and a 0.701 (0.693–0.708), m 0.083 (0.038–0.128) to
  30; the shipped constants (0.721, 0.095; 0.704, 0.080) sit inside both,
  so they stay. The strict drift check fails at deciles 0 and 9 only, as
  in `master`: to 40 by 0.001 beyond the tolerance, to 30 by 0.003.

## Boundaries

- Always: measurements through `tool/eval.dart`, 20,000 matches, one at a
  time; tests first.
- Ask first: any other constant of the bot (the read < 0.35 condition, the
  envite of 2, `_againstACut`, `betSignal`).
- Never: ship a variant that loses to `ref@master` on the same deals, that
  a rival who always calls or always refuses beats, or that shortens
  matches beyond the margin above.

## Discarded variants

- **The linear factor of the issue** (a): it takes from the mano what it
  gives the postre; 50.0 %.
- **Fewer bluffs as mano** (c), alone or with a rise: 49.7–50.2 %.
- **A rise for the last speaker only** (b): wins less than a rise with
  every paso (50.8 % at ×5 against 51.1 %), and at ×5 already makes El
  Farolero bluff every time three passed.
- **No cap**: El Farolero is beaten by a rival who always calls.
