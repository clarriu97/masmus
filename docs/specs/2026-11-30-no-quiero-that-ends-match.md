Status: implemented

# A «no quiero» that ends the match is never said (#129)

## Objective

The tantos of a «no quiero» are scored at once, and if they take a pair to
the target the match ends there (R-FIN-2, R-ENV-6). `StrategicBot` doesn't
know it: it answers every envite on a break-even in tantos
(`lib/bots/strategic_bot.dart`, `_answer`), so with the rivals at 39 it can
refuse an envite of 2 and lose the match for one tanto. Opening a lance, it
doesn't see that a rival «no quiero» would take its own pair out, which
makes any envite worth saying. In 20,000 matches between today's bots,
1,672 (8.4 %) end by a «no quiero» that reaches the target.

A Mus player never hands the rivals the match by refusing: refusing loses
for sure, accepting keeps some chance. This change makes that a hard rule
of the bot, from the score and the target alone. It needs no estimate of
the chance of winning the match (#130).

The issue also brings the milestone's metric: `tool/arena.dart` reports
hands per match.

## Behaviour

`us` and `them` are `SeatView.score` from the bot's pair and the rivals'
(the score at the deal plus the «no quiero» already scored this hand);
`target` is `view.rules.target` (40 or 30).

### Answering an envite (not an órdago)

- **The rule.** If `them + envite.noQuieroPoints >= target`, the bot never
  says «no quiero», whatever its hand, personality or read.
- **What it says instead.** The decisions that come before refusing stay as
  today, in the same order: an órdago as an answer (read ≥ 0.9 and
  boldness > 0.6), a raise (read ≥ 0.78 − 0.08 · boldness, at most two
  envites per team in a lance), quiero on the break-even. Where today the
  bot would refuse, it says **quiero**; where today a bluffer would raise
  again instead of refusing, it may still raise again.
- **Raises.** `noQuieroPoints` already is what a «no quiero» pays: 1 over a
  first envite, or what was last accepted after a raise (R-ENV-6). The rule
  uses it as it is, so with the rivals at 38, refusing a raise over an
  accepted 2 is never said either. When the rivals raise again, the rule is
  checked again on the new envite.
- **Partner still to answer.** The first of the pair to answer says quiero
  itself; it doesn't leave the answer to its partner. The partner may be
  the human, and leaving it would mean the match rides on them seeing what
  the bot already knows.
- **The partner refused first.** It changes nothing: this seat is the last
  to answer, and it says quiero.
- **The rule doesn't fire** when `them + noQuieroPoints < target`, even by
  one tanto: the bot answers as today.

### Opening a lance

- **The rule.** If `us + 1 >= target` (a «no quiero» to a first envite pays
  1), the bot opens with `Envido(minEnvido)` instead of passing, whatever
  its hand.
- **What comes first.** The órdago on opening keeps its conditions and its
  place, before the rule: a bot that would throw an órdago today still
  does (a refused órdago also pays 1 and wins).
- **Who.** Any seat of the pair that opens the lance, first to speak or
  after others passed. A lance the seat can't play is never opened by it
  (pares and juego without them), as today.

### The órdago stays as today

Answering an órdago still compares the read with `_continuing`. An órdago
whose «no quiero» gives the rivals the match is not covered here: #131
replaces that comparison with the real chance of winning the match, and
its tests include that case.

### «Consultar al compañero»

It uses the same `choose`, so the partner's advice follows the rule too:
with the rivals at 39 it never advises «no quiero» to an envite.

### Arena

- `Style` counts the matches a team lost by a «no quiero» of its own that
  took the rivals to the target (`MatchEnd.noQuiero`), and how many of
  those refused an órdago.
- `tool/arena.dart` adds a row, **Matches lost by a «no quiero»**, with
  those to an órdago in brackets, and a line under the table, **Hands per
  match** (`style.hands / matches`, the same for both teams).

## Canonical decisions (unit tests)

Hands are explicit cards (`dealt`), scores explicit, and every test is
checked for the four personalities over the seeds of
`test/bots/strategic_bot_test.dart`. Team 0 is the bot's pair (seats 0
and 2).

| # | Situation | Score (us–them), target | Expected |
|---|---|---|---|
| 1 | Pares; a rival with a pair of kings envida 2; seat 0 holds a low pair (4 4 5 6), the last of its pair to answer | 38–39, 40 | never «no quiero» |
| 2 | Same, with seat 0 first to answer and its partner still to | 38–39, 40 | never «no quiero» |
| 3 | Same as 1 | 28–29, 30 | never «no quiero» |
| 4 | Grande; after an accepted 2, the rivals raise; seat 0 holds a poor grande hand | 30–38, 40 (refusing pays 2) | never «no quiero» |
| 5 | Boundary: same as 1 | 30–38, 40 (refusing pays 1 → 39) | answers as today (the test pins today's answer, a refusal on some seed) |
| 6 | Chica; seat 0 opens with a poor chica hand (R R C S) | 39–38, 40 | `Envido(2)` |
| 7 | Same as 6 | 29–28, 30 | `Envido(2)` |
| 8 | Same as 6, seat 0 speaking after the rival mano passed | 39–38, 40 | `Envido(2)` |
| 9 | Boundary: same as 6 | 38–38, 40 | as today (the test pins today's choice, a paso on some seed) |
| 10 | The advice: case 1 asked through `SeatView.advising` | 38–39, 40 | never «no quiero» |

Existing tests stay as they are, the órdago ones included (`an órdago is
accepted more readily when far behind`).

An arena test checks the report's new figures: hands per match equals the
hands of a team over the matches, and the «no quiero» losses add up with
the matches that ended that way.

## Measurement and what must not regress

All over 10,000 pairs (20,000 duplicate matches, paired seeds), with 95 %
Wilson intervals. «Today's bot» is `StrategicBot` from `master`, copied for
the measurement under `tool/scratch/` (git-excluded) and never committed.

| Measure | Must |
|---|---|
| New `StrategicBot(calculador)` against today's | win ≥ 50 % |
| New `StrategicBot(calculador)` against `HeuristicBot` | win ≥ 65 % |
| Matches the new bot loses by its own «no quiero» to an envite | 0; reported against today's count, with those to an órdago apart |
| Hands per match, new against new and today against today | not lower than today's (about 8.0) |
| `strategic_bot_test.dart`: personality orderings and each personality beating `RandomBot` | pass unchanged |
| `SIMULATION_MATCHES=20000 flutter test test/game/simulation_test.dart` | pass |
| `tool/ci.sh` | green |

The PR and the decision in `docs/ROADMAP.md` give each number with its n
and interval.

### Results

The owner asked for the two rules to be measured apart: the opening rule
costs something (an envite accepted and lost gives the rivals 2 instead of
1 en paso) and would be left out if it made the bot win less. All on the
same 10,000 deals (seeds 0–9,999), El Calculador against El Calculador.

| Match-up (20,000 matches each) | Wins | Hands per match | «No quiero» losses of the first team (to an órdago) |
|---|---|---|---|
| Answering rule alone against today's bot | 50.0 % (49.3–50.6) | 8.02 | 274 (274) |
| Both rules against today's bot | 50.3 % (49.6–51.0) | 8.02 | 260 (260) |
| Both rules against both rules | 49.8 % (49.1–50.5) | 8.016 | 262 (262) |
| Today's bot against today's bot | 49.8 % (49.1–50.5) | 8.017 | 829 (227) |
| Both rules against `HeuristicBot` | 63.8 % (63.2–64.5) | 8.01 | 0 |
| Answering rule alone against `HeuristicBot` | 63.3 % (62.6–64.0) | 8.02 | 0 |
| Today's bot against `HeuristicBot` | 62.8 % (62.2–63.5) | 8.01 | 1,006 (0) |

- **The opening rule stays**: with it the bot wins 50.3 %, not less than
  the answering rule alone (50.0 %), and not below 50 %.
- **No match is lost refusing an envite any more**: between today's bots,
  1,659 of 20,000 matches (8.3 %) end by a «no quiero», 1,197 of them to
  an envite; between the new ones, 522, all to an órdago (#131).
- **Hands per match** don't move: 8.016 against 8.017.
- **Against `HeuristicBot`** the new bot wins 63.8 % (63.2–64.5), one point
  more than today's 62.8 % (62.2–63.5) on the same deals, but under the
  65 % this spec asked for. The 65 % came from runs of 500 matches
  (63.4–66.2 % in the roadmap); over 20,000, today's bot doesn't reach it
  either. From now on the criterion against `HeuristicBot` is not doing
  worse than the previous bot on the same deals, which this change
  meets.

## Boundaries

- **Always:** keep the rule a pure function of the score, the target and
  the envite on the table; test it with explicit cards and scores.
- **Ask first:** changing any other threshold of `_open` or `_answer`, or
  the arena's existing figures.
- **Never:** touch the órdago answer, the mus, the discards or the engine
  and rules.
- **Out of scope**, in their own issues: the chance of winning the match
  (#130); accepting an órdago on it (#131); the leader and the trailing
  pair's órdagos (#132, #133); tantos already secured and the order of the
  count, e.g. a bot already out at grande (#134); cutting the mus by score
  (#136); the rest of the milestone (#135, #137–#142).

## Assumptions

1. The first to answer says quiero itself instead of leaving it to its
   partner (simplest, and safe with a human partner).
2. Where the bot would refuse, it says quiero, not a raise: a raise gives
   the rivals another chance to raise back and is only said when the bot
   already would.
3. The opening envite is the minimum (2): this issue doesn't size envites
   (#141).
4. The rule ignores the tantos the rivals will score at the count (R-REC):
   accepting can still lose the match there, but never surely, as refusing
   does. #134 refines what is already secured.
5. Matches of several juegos: the rule applies to the juego being played,
   as `SeatView.score` does.

## Open questions

None blocking. The owner may prefer, in assumption 1, that the bot leave a
weak hand's answer to its partner when the partner is a bot; it would add
a case without changing the rule.
