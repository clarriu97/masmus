Status: implemented

# Accept an órdago on the real chance of winning the match (#131)

## Objective

Answering an órdago, `StrategicBot` compares its read of the lance with
`_continuing(view, give: envite.noQuieroPoints)`
(`lib/bots/strategic_bot.dart`, `_answer`): `0.5 + lead / target`, clamped
to 0.05–0.95. That line is blind to how much is left and to who is mano, so
it undervalues the end of the match: refusing at 35–30 (they get 1, 35–31)
is worth 0.60 to it and about 0.69 measured; refusing at 30–35 (30–36) is
worth 0.35 to it and about 0.23 measured.

This change makes the bot compare its read with `matchChance` (#130) of the
score after refusing, with the mano of the next hand. The leader near the
end refuses more readily, the trailing pair accepts more readily, and a
refusal that hands the rivals the match is never said.

It is a style change: the owner accepts it without a win-rate gain,
provided it doesn't lose (prototype `accept`: 50.1 % (48.6–51.7) over 4,000
matches against the current bot).

## Today

Acceptance of an órdago by `StrategicBot(calculador)` in mirror matches to
40 (research §2.2, 20,000 matches, seeds 1–8 × 2,500), with some pair at 30
or more, by our lead:

| Lead (us − them) | Accepts | n |
|---|---|---|
| ≤ −15 | 72.3 % (71.0–73.5) | 5,013 |
| −14…−5 | 38.9 % (38.0–39.8) | 10,890 |
| −4…4 | 17.6 % (16.9–18.3) | 12,102 |
| 5…14 | 7.3 % (6.9–7.7) | 13,127 |
| ≥ 15 | 1.5 % (1.4–1.7) | 17,642 |
| both below 30 | 1.9 % | 16,596 |

## The comparison

In `_answer`, when `envite.ordago`:

```dart
if (_ourNoQuieroLoses(view, envite)) return const Quiero();
final refusing = nextHandChance(view, give: envite.noQuieroPoints);
return read > refusing + (partnerAnswers ? clearOrdago : 0)
    ? const Quiero()
    : const NoQuiero();
```

- **`read`** is unchanged: the chance of winning the lance with the same
  discounts and signals as today (`betSignal` per rival envite,
  `raiseSignal`, `partnerSignal`, clamped to 0–1).
- **`refusing`** is `matchChance(us, them + give, target, mano: manoNext)`:
  - `us`, `them`: `view.score` from this seat's pair, i.e. `scoreNow` (the
    score at the deal plus the «no quiero» already scored this hand).
  - `give`: `envite.noQuieroPoints`, what a «no quiero» pays at once
    (R-ENV-6, R-ENV-7: 1, or the last accepted stake before the órdago).
  - `target`: `view.rules.target` (30 or 40); `matchChance` picks that
    target's constants.
  - **`manoNext`**: whether this pair holds the mano of the next hand.
    After a refusal that doesn't end the match, the hand goes on and the
    next one is dealt to `nextSeat(hand.mano)` (R-FIN-4, `MatchState`
    `nextHand`). `SeatView.mano` is `hand.mano`, already the cutter's seat
    after a cut in mus corrido (R-MUS-5), and the seat after it always
    belongs to the other pair, so
    `manoNext = teamOf(view.mano) != teamOf(view.seat)`. Being mano now
    means being postre next.
- **When refusing hands the rivals the match** (`them + give ≥ target`,
  R-FIN-2), the bot says «quiero» whatever its read and whether or not its
  partner can still answer: refusing loses for sure, accepting doesn't. This
  reuses #129's `_ourNoQuieroLoses(view, envite)` (in `master` once #144 is
  merged; this branch rebases on it first), which today only reaches
  envites that aren't órdagos. `matchChance` would return 0 there anyway; the
  explicit check is what makes a read of 0 accept too (the comparison is
  strict) and keeps one rule for envites and órdagos.
- **The partner margin** stays: with the partner still to answer
  (`envite.responders.length > 1`), the read must beat `refusing +
  clearOrdago` (0.1), so the first to answer leaves doubtful órdagos to its
  partner, except when refusing loses the match (above).
- **Boldness** does not enter the acceptance of an órdago, as today. The
  issue's "same boldness shifts as today" are none for this decision.
  Personalities still differ in how they answer envites and throw órdagos.
- `_continuing` stays: `_open` still uses it for the desperate órdago. Its
  removal goes with #132/#133, which own `_open`.

`StrategicBot.nextHandChance(view, give:)` is a public static method: the
chance of winning the match once this hand ends with `give` more tantos for
the rivals, with the next hand's mano. A test pins it against
`matchChance` without sampling, and #132 can reuse it (as built: the spec
first named it `refusingOrdago(view, envite)`, `@visibleForTesting`; the
project uses no such annotation and the general name serves both
issues). Nothing else changes in
`StrategicBot`, `Knowledge`, the engine or the UI. «Consultar al
compañero» uses the same `choose`, so the advice follows.

## Tests

`test/bots/strategic_bot_test.dart`, group `envites`, with explicit hands
from `_match` and `_playAll`, rival seat 1 throwing the órdago at grande
after the cut, and `_choices` over the usual seeds (the read samples):

1. **The value refusing is worth** (pure, no sampling): at 40, scores
   35–30, 30–35 and 0–0, with an órdago over no previous envite, the bot's
   refusing value equals `matchChance(us, them + 1, 40, mano:
   teamOf(mano) != team)` for a match whose mano is in the other pair and
   one whose mano is in ours, and the two differ; same at 30 with 25–20.
   After an accepted envite of 2 and an órdago over it, `give` is 2.
2. **Ahead near the end, refuses a good hand**: at 38–20 (to 40), seat 0
   with `R R R 7` at grande (a good read, well below the ~0.94 refusing is
   worth) says «no quiero» for every seed, last to answer. Same at 28–10 to
   30. (Issue criterion: "at 38–20, refuses with a read of 0.6".)
3. **A refusal that loses the match is never said**: at 38–39 (to 40),
   seat 0 with `4 5 6 7` (the worst grande) says «quiero» for every seed,
   both as the last to answer and with its partner still to answer. Same
   at 28–29 to 30. After an accepted envite of 2 at 36–38, refusing gives 2
   and reaches 40: «quiero» too; at 36–37 with no previous envite, refusing
   gives 1 and reaches 38: this rule doesn't fire (the bot decides on the
   comparison).
4. **Far behind, accepts**: the existing test (`R C 7 5`, 5–35 accepts,
   35–5 refuses) still holds, and gets its 30-tanto twin (5–25, 25–5).
5. **The partner margin**: with seat 0 first to answer and its partner
   still to answer, a hand that accepts as last to answer at a level
   endgame score (`R R R C` at 35–35) is left to the partner when its read
   doesn't clear the margin. Kept only if a hand makes it deterministic
   across seeds while building; otherwise the margin stays covered by
   reading the code and the arena, and the spec says so in the PR.

The existing personality test (orderings of envites, bluffs, acceptance and
cuts, each personality beating `RandomBot`) and the arena test against
`HeuristicBot` must keep passing unchanged.

## Measurement

With a script outside the repo (in the shared notes folder, as #129's
`129-measure/`), comparing the new bot with a frozen copy of the bot in
`master` before this change (`baseline_bot.dart`), 20,000 duplicate matches
to 40 (10,000 paired deals, seeds split across processor cores with
`Isolate.run`), 95 % Wilson intervals:

| What | Must hold |
|---|---|
| New against the baseline, same deals | ≥ 50 %, or its interval contains 50 % |
| New against `HeuristicBot`, same deals as the baseline against it | not below the baseline (62.8 % over 20,000 on `master` before #129; remeasured on the rebased `master`) |
| Hands per match (arena, from #129) | not lower than the baseline's |
| Acceptance of órdagos by lead band (table above), mirror matches of the new bot and of the baseline, 20,000 each | reported before and after; expected: higher when trailing near the end, lower when leading near the end, unchanged with both below 30 |
| Matches won by refusing an órdago against matches lost by refusing | reported |

Also, before the PR:

- `MATCH_CHANCE_MATCHES=20000 flutter test
  test/bots/match_chance_fit_test.dart`: if it fails, refit both targets
  with `dart run tool/match_chance.dart 40 20000` and `30 20000` and update
  `matchChanceConstants` in the same PR.
- `SIMULATION_MATCHES=20000 flutter test test/game/simulation_test.dart`.
- `tool/ci.sh`; `tool/ci.sh all` on the pushed head for `local-e2e`.

The numbers (n, intervals) go in the PR and in a decision in
`docs/ROADMAP.md`.

## Boundaries

- **Always**: tests first; every number with n and interval; the bot stays
  deterministic for a seed.
- **Ask first**: any change to `read` (the signals of an órdago), to
  `clearOrdago`, or a boldness term in the acceptance.
- **Never**: touch `_open` (who throws órdagos: #132 the leader, #133 the
  trailing pair) or the answer to envites that aren't órdagos (#129);
  calibrate the read against órdagos at level scores (#135, the exploit of
  refusing almost every órdago at level scores); account for tantos
  pending in the hand or the order of the count (#134); juegos won in
  matches of 3 or 5 (#142).

## Success criteria

- The órdago answer uses `matchChance` with the next hand's mano; a refusal
  that hands the rivals the match is never said.
- Tests 1–4 (and 5 if deterministic) pass; the existing bot tests pass.
- The measurement table holds; the acceptance by band and hands per match
  are reported.
- The refit check, the 20,000-match simulation and `tool/ci.sh` are green.

## Assumptions

1. `view.score` (`scoreNow`) is the score to evaluate: the tantos of lances
   still pending in the hand (en paso, accepted envites, and the
   combinations the bettor also collects at pares, juego and punto after a
   «no quiero», R-ENV-6) are ignored, as everywhere else in the bot (#134).
2. The next hand's mano is `nextSeat(view.mano)`; in a match of 3 or 5
   juegos, a refusal that ends the juego takes the lost branch, and the
   next juego's mano doesn't matter.
3. `matchChance`'s constants were fitted on the current bots; this change
   moves acceptance only, so the curve should barely move. The refit check
   decides.
4. With refusing lost, the first to answer accepts instead of leaving it to
   its partner, consistent with #129 for envites. The alternative (leave it
   to the partner, who must then accept) is listed below.
5. No boldness term, as today.
6. The issue's "read of 0.6" at 38–20 is met by a hand whose read is below
   refusing (~0.94), not by forcing a read of exactly 0.6: reads are
   sampled.

## Open questions

None blocking; the simplest option was taken in each case.

- Should the first to answer leave a lost-anyway órdago to a partner who may
  hold more? Not done (assumption 4); measurable later.
- Should boldness shift acceptance (e.g. ±0.1 per unit from the middle)?
  Not done; it would move the personality metrics the personality test
  pins.

## As built

- **Tests**: 1, 3 and 4 as written; 2 uses `R C 7 5` (a read of `R R R 7`
  is above what refusing is worth at 38–20); 3's case after an accepted
  envite became an órdago over a raise (accepted 2 at 36–36 accepts, at
  36–35 decides on the comparison). Test 5 was dropped: no hand made the
  partner margin deterministic across seeds; the margin is unchanged code.
- **`_continuing`** is gone: #132 stopped `_open` from using it, and this
  change removed its last use.
- **Measured** (20,000 duplicate matches each, 95 % Wilson), rebased on
  #132 and with `matchChance` refitted:
  - new against the bot in `master`: 50.1 % (49.4–50.8) to 40;
  - before #132: 50.0 % (49.3–50.7) to 40, 50.1 % (49.4–50.8) to 30, and
    63.8 % (63.2–64.5) against `HeuristicBot`, the same as the baseline
    (`HeuristicBot` never throws an órdago); not remeasured after the
    rebase;
  - acceptance by lead band: in `docs/ROADMAP.md`, as expected except
    "unchanged with both below 30", which rose from 1.9 % to 2.6 %;
  - **hands per match go down**, 8.12 against 8.14 in mirror matches
    (−0.019 ± 0.006 paired by seed), against the criterion "not lower":
    more accepted órdagos end more matches. Left to the owner.
  - Matches lost by refusing an órdago: none by construction when the
    refusal hands the match; not measured otherwise.
- **Refit and drift**: `a` moved beyond its interval at both targets, so
  the constants were refitted (numbers in `docs/ROADMAP.md`). The strict
  drift test fails at deciles 0 and 9, as in `master`; deciles 1–8 fit.
