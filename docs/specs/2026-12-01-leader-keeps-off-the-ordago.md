Status: implemented

# The leader does not stake the match on an órdago (#132)

## Objective

`StrategicBot._open` throws an órdago on two conditions
(`lib/bots/strategic_bot.dart`):

```dart
final nearTheEnd = max(view.score[0], view.score[1]) >= view.rules.target - 10;
if ((nearTheEnd && chance >= 0.95 - boldness * 0.15) ||
    (_continuing(view, give: 0) < 0.15 && chance >= 0.6)) {
  return const Ordago();
}
```

`nearTheEnd` looks at the higher of the two scores, so it fires the same for
the pair close to winning as for the pair behind. Measured on 20,000 mirror
matches of `StrategicBot(calculador)` to 40 (research,
`tasks/endgame-research.md` §2.2): with some pair at 30 or more, a pair 15 or
more ahead opens with an órdago in 15.8 % (15.3–16.2) of its opening
decisions, a pair 5 to 14 behind in 16.3 %. Per hand, a pair close to the
target (≤ 5 left) with rivals far (≥ 15 left) throws 0.42 ± 0.02 órdagos. A
match lasts about 8.0 hands and 57.6 % end in an accepted órdago.

Sources (Fournier, mustembleque, maratonesdemus; research §3.1) and the owner
say the pair close to winning plays carefully: it adds tantos little by little
instead of letting the rivals win everything on one lance. The owner finds 8
hands per match far too short; many matches ending in an órdago near the end
is fine.

This change makes the leader's órdago depend on how much it has to lose: the
surer it is to win the juego, the surer it must be of the lance to stake it.
**A change of style**: it is not asked to win more, only not to lose.

## The rule

Let `W = matchChance(us, them, target, mano: nextMano)`
(`lib/bots/match_chance.dart`), where `us` and `them` are `view.score` from
this bot's team, `target` is `view.rules.target`, and `nextMano` is whether
this bot's team is mano of the **next** hand (`teamOf(view.mano) !=
teamOf(view.seat)`, since the mano moves one seat to the right). The score is
`SeatView.score`, the score at the deal plus what «no quiero» already paid in
this hand; the hand's pending tantos are what is at stake, so the score the
match goes on from is the one before the next deal, as the research's
prototype evaluated it.

Opening a lance (nobody has bet in it yet), with `chance` the lance read and
`b` the personality's boldness:

- **The leader, `W ≥ leaderAt` (0.7)**: órdago only if
  `us >= target − 10` and
  `chance >= max(0.95 − 0.15·b, W + leaderMargin − leaderDaring·(b − 0.5))`,
  with `leaderMargin = 0.05` and `leaderDaring = 0.1`.
  - The first term is today's bar, unchanged; the second raises it as the
    juego gets surer. At W ≥ about 0.95 the bar is above 1 for every
    personality but La Temeraria, and the leader never opens with an órdago.
  - `nearTheEnd` reads only this team's score here. With W ≥ 0.7 the leader
    is ahead, so this is what `max` gave anyway; it is written as `us` so it
    says what it means.
  - The second condition of today (`_continuing < 0.15`) can't fire for a
    leader (`_continuing ≥ 0.5` when ahead); the leader's branch replaces both.
- **Everyone else, `W < 0.7`**: exactly today's two conditions, `nearTheEnd`
  on `max` included. The pair behind órdagos as today until #133 rewrites its
  branch («desperate», W < 0.3); the band 0.3 ≤ W < 0.7 (both close, or near
  even) also stays as today.
- **What the leader says instead**: nothing new. If the órdago doesn't fire,
  `_open` goes on as today: envido with `chance >= 0.64 − 0.1·b`, else a bluff
  or paso.
- **Personalities** are numbers: boldness moves the leader's margin
  (`− 0.1·(b − 0.5)`: El Prudente +0.03, El Calculador 0, El Farolero −0.02,
  La Temeraria −0.04), never a name. El Calculador gets exactly the research's
  prototype `restraint`, the variant that was measured.

The bar and the órdago predicate are pure static functions, so their
boundaries are tested exactly, without sampling (see test 5 for the
predicate):

```dart
/// The lance read this bot needs to open with an órdago when its pair
/// leads the juego with chance [matchChance] (at least [leaderAt]).
static double leaderOrdagoBar(double matchChance, double boldness);
```

Constants (`leaderAt`, `leaderMargin`, `leaderDaring`) are named statics with
a doc comment, like the bot's other thresholds.

Values of the bar at 40 (W with the next hand's mano ours / not ours):

| Score | W | Calculador | Prudente | Temeraria | Today (Calc.) |
|---|---|---|---|---|---|
| 30–26 | 0.661 / 0.647 | today's rule | today's rule | today's rule | 0.875 |
| 32–25 | 0.764 / 0.752 | 0.875 | 0.92 | 0.815 | 0.875 |
| 35–25 | 0.856 / 0.848 | 0.898 | 0.928 | 0.858 | 0.875 |
| 38–15 | 0.971 / 0.969 | 1.019 (never) | 1.049 (never) | 0.979 | 0.875 |
| 25–35 | 0.152 / 0.144 | today's rule | today's rule | today's rule | 0.875 |

At 30, 28–5 gives W 0.974 / 0.972 and 25–15 gives 0.864 / 0.855.

## Canonical decisions (unit tests)

In `test/bots/strategic_bot_test.dart`, group `envites`, from explicit cards
and scores, with the file's helpers (`_match`, `_playAll`, `_choices` over
seeds 0–4): seat 0 holds the hand, seat 1 is mano and cuts («no hay mus»), so
seat 0 is postre; seats 1, 2 and 3 say paso at grande and seat 0 opens it
(the group's `grande(hand, score:)` helper plus three `Paso`s).

1. **The leader keeps off**: `R R C S` at grande (read ≈ 0.965 measured over
   20,000 samples; today's bar 0.875), at 38–15 to 40 → no choice is an
   órdago on any seed.
2. **The same hand behind still throws it**: `R R C S` at 15–38 → every
   choice is an órdago (today's rule; both of today's conditions hold).
3. **Both targets**: the same pair of tests at 28–5 and 5–28 to 30.
4. **Bar boundaries** (`leaderOrdagoBar`, exact):
   - At W = 0.7 with b = 0.5: 0.875 (today's term wins).
   - At W = 0.85 with b = 0.5: 0.90 (the leader's term wins); with b = 0.2:
     0.93; with b = 0.9: 0.86.
   - At W = 0.95, b = 0.5: 1.0 (an órdago needs a sure lance).
   - Monotone: never lower than today's bar, non-decreasing in W,
     non-increasing in boldness.
5. **The threshold of the leader's branch**, exact, through the pure
   predicate the bot's `_open` calls, `static bool
   opensWithOrdago({chance, us, them, target, nextMano, boldness})`
   (today's `_continuing(give: 0)` is computed from `us`, `them` and
   `target` the same way):
   - 30–26 to 40 (W 0.66 / 0.65), b = 0.5, chance 0.88 → órdago (today's rule).
   - 35–25 (W 0.85), b = 0.5: 0.005 under the bar → no; 0.005 over → órdago.
   - 29–10 (W ≈ 0.90, own score below 30), chance 1.0 → no (`us < target −
     10`, as today).
   - 25–35 and 15–38, chance 0.88 → órdago, unchanged.

Why not the issue's example (`R R R 7`, postre, 35–25 vs 25–35): its read is
0.995 (20,000 samples), above the leader's bar at 35–25 (0.898), so the
leader would still throw it; and a read near the bar is unstable with the
bot's 80 samples (standard error ≈ 0.03). The tests use scores where the
two bars are far apart. The issue's 25–35 órdago holds today and keeps
holding.

Existing tests stay green unchanged, in particular «never goes to órdago at
grande with four aces», «an órdago is accepted more readily when far behind»
and the personality orderings.

## Measurement

Arena runs, 20,000 duplicate matches (10,000 paired deals), to 40, one juego,
split across processor cores with `Isolate.run` as `tool/match_chance.dart`
does, seeds as #129 used them so deals are the same for both bots. Wilson 95 %
intervals.

- **Previous bot**: a frozen copy of `StrategicBot` from `origin/master` at
  the rebase (with #129, and #131 if merged by then), kept outside git in the
  shared notes folder as #129 did (`baseline_bot.dart`).
- **Win rate against the previous bot**: reported; its interval must reach
  50 % (upper bound ≥ 50 %).
- **Win rate against `HeuristicBot`**, the new bot and the previous bot on the
  same deals: the new one's interval must reach the previous one's point
  estimate (62.8 % over 20,000 before #129; re-measured on the rebased base).
- **Leader's órdagos per hand**, bucket «we are close, they are far» (≤ 5
  left, ≥ 15 left, by the score at the deal), in mirror matches of the new
  bot: below half of today's 0.42 (< 0.21), with its Poisson interval. Also
  reported for the other buckets of research table 2.2, to show the trailing
  side unchanged. Measured with a port of `tasks/endgame_measure.dart`
  outside git.
- **Share of matches ending in an accepted órdago** (today 57.6 %): reported,
  no threshold (the owner is fine with many).
- **Hands per match**, from `tool/arena.dart` (#129): must go up from the
  previous bot's on the same deals (about 8.0).
- **Must not regress**: the personality orderings and «each beats
  `RandomBot`» in `strategic_bot_test.dart` (the bluff share divides by
  envites + órdagos, so fewer órdagos move it); the arena test against
  `HeuristicBot`; the simulation (`SIMULATION_MATCHES=20000`).
- **`matchChance` drift**: fewer órdagos lengthen matches and move its curve.
  `MATCH_CHANCE_MATCHES=20000 flutter test
  test/bots/match_chance_fit_test.dart`; if it fails, refit with
  `dart run tool/match_chance.dart 40 20000` and `30 20000` and update
  `matchChanceConstants` in the same PR. The bar is defined on W, so a refit
  moves it slightly; the unit tests use scores far from the boundaries for
  that reason.

## Commands

```bash
flutter test test/bots/strategic_bot_test.dart
dart run tool/arena.dart strategic heuristic 250
MATCH_CHANCE_MATCHES=20000 flutter test test/bots/match_chance_fit_test.dart
SIMULATION_MATCHES=20000 flutter test test/game/simulation_test.dart
tool/ci.sh
tool/ci.sh all   # on the pushed head, for local-e2e
```

## Boundaries

- **Always**: the bar is a pure function of W and boldness; numbers in the PR
  and the roadmap come with n and intervals; one commit per task; the roadmap
  gets the decision in the same PR.
- **Never**: touch `_answer` (the órdago answer is #131's, the envite answers
  #129's), the trailing pair's órdago (#133), the mus cut (#139 and on), or
  `HeuristicBot`; add logic by personality name; add a dependency.
- **Ask first**: if the leader bucket doesn't drop below 0.21, or the bot
  loses against the previous one or `HeuristicBot`, report with numbers
  before changing `leaderMargin`, `leaderAt` or the shape of the rule.

## Success criteria

- `leaderOrdagoBar` and the canonical decisions above, tested and green.
- The leader's órdagos per hand in «close / far» below 0.21; hands per match
  up; win rate not below 50 % against the previous bot nor below the previous
  bot against `HeuristicBot`, within intervals, over 20,000 matches.
- Personality orderings kept; `tool/ci.sh`, the 20,000-match simulation and
  the strict drift test green (constants refitted if needed).

## Assumptions

1. **Only the leader's side changes.** The issue says «`nearTheEnd` stops
   looking at the rivals' score»; applied to everyone, it would also stop
   the pair behind from opening with an órdago at 25–35, which #133 owns and
   the orchestrator asked to keep. So `nearTheEnd` reads this team's score
   only in the leader's branch (where it equals `max`), and stays as today
   for W < 0.7.
2. **W with the next hand's mano**, from `SeatView.score`, as the research's
   prototype did. If #131 lands first with a helper that evaluates W from a
   `SeatView`, this change uses it instead of its own.
3. **Boldness centred at 0.5** (`− 0.1·(b − 0.5)`), so El Calculador keeps
   the measured prototype and the others move symmetrically, as `cutDaring`
   does. The issue's `− boldness·k` would lower El Calculador's margin too.
4. **`leaderAt = 0.7` and `leaderMargin = 0.05`** come from the prototype;
   `leaderDaring = 0.1` is a choice, small next to the 0.15 of today's bar.
5. The previous bot for the arena is a copy outside git, not a switch in the
   production bot: no testing-only flags in `lib/`.
6. Matches of 3 or 5 juegos use the current juego's score (`SeatView` has no
   `games`); that is #142.

## Result

Measured after refitting `matchChance` (below), 20,000 matches each.

- **Leader's órdagos per hand**, «we are close, they are far», mirror
  matches: 844 in 8,167 hands, 0.103 (0.100–0.107), against 2,880 in
  6,725, 0.428 (0.413–0.444), for the previous bot on the same seeds.
  Other buckets: «they are close, we are far» 7,198 in 8,167 (5,184 in
  6,725 before); both close 1,594 in 3,476 (1,538 in 3,346); both far
  5,308, as before.
- **Hands per match**, mirror matches: 8.11 (8.09–8.13) against 8.00
  (7.98–8.02); the duplicate arena against the previous bot, 8.07.
- **Ends**: an accepted órdago 8,450 (42.3 %, 41.6–42.9) against 11,700
  (58.5 %, 57.8–59.2); the count 11,124 against 7,749; a «no quiero» 426
  against 551. Who threw the órdago that ended the match, by the
  thrower's W: leader (≥ 0.7) 4,688 against 7,983, level 2,056 against
  2,164, behind (< 0.3) 1,706 against 1,553.
- **Win rate**: 50.3 % (49.6–50.9) against the previous bot;
  64.8 % (64.2–65.5) against `HeuristicBot`, the previous bot 63.8 %
  (63.2–64.5) on the same deals.
- **`matchChance`**: the strict drift test failed at decile 0 for both
  targets (predicted 0.066, observed 0.047 at 40). Refitted on 20,000
  matches: 40, a 0.783 (0.776–0.790), m 0.153 (0.105–0.201); 30, a 0.809
  (0.801–0.818), m 0.160 (0.111–0.209); 8.12 and 5.98 hands per match.
  With these the strict test still fails at decile 0 only: predicted
  0.064, observed 0.049 at 40 (14,219 deals); 0.067 and 0.053 at 30
  (8,579 deals); tolerance 0.009 and 0.011. The logistic form can't follow
  the tail now that the leader seldom gives a match away; changing the form
  is left to an issue of its own. The default run of the test passes.
- **Deviations**: `opensWithOrdago` is a plain public static, not
  `@visibleForTesting` (`meta` is not a direct dependency). After the
  refit 31–26 sits on W 0.700, so test 5 uses 30–26, and the 35–25 case
  takes its reads 0.005 either side of the bar computed from
  `matchChance`, so a later refit can't break it.
- The simulation (`SIMULATION_MATCHES=20000`) passes.

## Open questions

None blocking. If the measurement misses the leader-bucket target, the
margin or the threshold is the knob, reported to the owner before turning it.
