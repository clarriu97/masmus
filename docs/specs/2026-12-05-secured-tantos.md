Status: draft

# The tantos already secured and the order of the count (#134)

## Objective

#134 says a bot sees only `scoreNow` (the score at the deal plus the
tantos of «no quiero» already paid), not the tantos of the lances already
closed in the hand, which are counted first (R-REC-1, R-REC-6). So it
doesn't know whether its pair already goes out before the lance in play,
or whether the rivals do. The issue proposes: estimate with `Knowledge`
the tantos each pair takes in the closed lances; if we go out, the lance
in play doesn't matter (pass or refuse); if the rivals do, our envite is
worth nothing.

Its figures (3.9 % of the matches ending in the count decided by the
order) predate #131, #132, #133, #135 and #151. Re-measured on `master`
(`812d0af`): **the situation is more frequent than the issue said, but
it costs few matches, and the bot can seldom tell it is in it.** The
issue's behaviour (pass and refuse when out) doesn't win; what wins a
little is about órdagos. The owner decides below whether that is worth a
change or the issue closes.

## Evidence on `master`

El Calculador, to 40, 20,000 mirror matches (seeds 0–19,999), through the
runner with a prototype probe in `MirrorTally` (not part of this change):
at every decision in a lance, it counts the closed lances with the real
hands, in order, from `scoreNow`, and tells whether a pair already reaches
the target before the lance in play («out») or the rivals do («doomed»).

### How often the order decides

- **Matches ended by the count**: 11,466 (57.3 %). **The loser would have
  gone out too in 791 of them: 6.9 % (6.4–7.4)**, 4.0 % of all matches.
  The issue's 3.9 % of count endings was measured when 34 % of matches
  ended in the count; #135 made far more reach it.
- **Hands with a decision taken while a pair is already out**: 4,275, in
  21 % of the matches. 0.92 % of all decisions in a lance (15,544 of
  1,692,221), by lance: chica 4,145, pares 4,388, juego 3,907, punto
  3,104.

### What it costs today

Everything said in a lance by a pair that is already out is free, except
an órdago (an accepted one decides the match before the count, R-FIN-3)
and a «no quiero» whose points take the rivals to the target (#129
already says quiero then). So the cost is the matches the out pair loses:

| Out pair's moves | Count |
|---|---|
| Opens: envite / paso / **órdago** | 2,628 / 1,191 / **595** |
| Answers an envite: quiero / no quiero / raise | 491 / 634 / 98 |
| Answers an órdago: **quiero** / no quiero | **211** / 2,519 |

- **The out pair lost 157 of those 4,275 hands' matches** (139 to an
  accepted órdago, 18 at the count after a refusal paid the rivals enough
  to go out first): **0.8 % of all matches**.
- **The doomed pair** opened with an órdago 1,902 times (envite 609, paso
  1,096) and won 157 matches.

So a bot that never erred here would gain at most ~0.4 points against
today's, on paired deals.

### What the bot can know

Who took a lance en paso or querido depends on hands the bot doesn't see.
With `Knowledge` (the hands dealt agreeing with the declarations, the
señas and the cut, 200 samples, measured in the mirror of prototype C
below), the estimated chance of being out when the pair really is out
spreads over the whole range:

| Estimate | < 0.5 | 0.5–0.8 | 0.8–0.9 | ≥ 0.9 |
|---|---|---|---|---|
| Decisions really out | 1,728 (17 %) | 1,959 (19 %) | 1,982 (19 %) | 4,624 (45 %) |

The bot is sure of being out (≥ 0.9) in under half of the decisions
where it is.

## Prototypes

Each through `just arena strategic ref@master` (10,000 duplicate pairs,
seeds 0–9,999, interval from the pairs) and `just mirror strategic`. The
bot computes (ours, theirs), the chances of going out first, only when
the closed lances can take some pair to the target at most (else no
sampling, no extra random draws). `outAt` is the confidence it acts on.

| Variant | vs `ref@master` | Mirror hands | Out pair's lost matches (mirror) |
|---|---|---|---|
| `master` | — | 8.35 | 157 |
| A: the issue's rule: out ≥ 0.9 → paso, no quiero (quiero if the refusal pays the rivals out), refusing an órdago worth `ours + (1 − ours − theirs)·nextHandChance`, no opening órdago unless the lance read beats that | 49.9 % (49.8–50.0) | 8.36 | 132 |
| A with `outAt` 0.6 | 49.8 % (49.6–49.9) | 8.36 | 121 |
| B: only the órdago parts of A (answer and opening guard) | 49.9 % (49.8–50.1) | 8.35 | 134 |
| A + doomed ≥ 0.9 → órdago whenever legal, else quiero / paso | 50.1 % (50.0–50.3) | 8.36 | 196 |
| **C: B + doomed ≥ 0.9 → órdago** | 50.2 % (50.0–50.3) | 8.35 | 206 |
| **C with `outAt` 0.8** | **50.3 % (50.1–50.4)** | 8.35 | 284 |

- **The issue's rule doesn't pay.** Passing and refusing when out gains
  nothing when the bot is right (anything goes) and loses the lance when
  it is wrong. Every variant with it is at or below 50 %.
- **Guarding the órdago when out** (B) avoids a few losses (157 → 134 in
  the mirror) but doesn't show against `ref@master`: the bot is seldom
  sure, and where it is the risk was small.
- **The gain is the doomed pair's órdago** (C): when the rivals already go
  out at the count, an órdago is the only way to win, and it costs
  nothing in the worlds where the estimate is right. Against
  `ref@master`, which can't see that it is out and accepts some of them,
  that wins 0.2–0.3 points. In the mirror the doomed órdagos double and
  out pairs that don't know it lose more of them (157 → 284 per 20,000),
  so part of the gain is against a bot that can't see the count, not
  against a careful player: a person who knows they go out refuses.

### C with `outAt` 0.8, `just bot-issue` against `ref@master`

20,000 matches per run, seeds as the runner's.

- **To 40**: 50.3 % (50.1–50.4), 8.35 hands per match (8.35 before).
- **To 30**: 50.5 % (50.4–50.6), 6.19 hands.
- **Against `HeuristicBot`**: 65.7 % (65.1–66.3); the previous bot 65.4 %
  (64.8–66.0), on the same deals; 8.05 hands both.
- **Mirror**: 8.35 hands (8.35); ended by the count 56.8 % (57.3 %), by an
  accepted órdago 43.2 % (42.7 %). Órdagos thrown per match at −4…4
  0.581 (0.552), the rest within noise.
- **`matchChance`**: the strict drift check passes at every decile, to 40
  and to 30; no refit needed.

## The rule (proposed if the owner wants a change: C, `outAt` 0.8)

In `StrategicBot.choose`, on a lance:

1. When the lances closed this hand (`LanceClosed` in the log) can take
   some pair to the target, `Knowledge.goesOutFirst(closed, score, target,
   random)` deals the unseen hands as every estimate does and counts the
   closed lances in order with them (R-REC-2 to R-REC-6): the chance that
   this pair reaches the target first (`ours`) and that the rivals do
   (`theirs`). Otherwise both are 0 and nothing is drawn, so decisions
   elsewhere don't move.
2. **Doomed**: `theirs ≥ outAt` (0.8): órdago whenever it is legal;
   otherwise quiero to an órdago and paso when opening.
3. **Answering an órdago**: refusing is worth `ours + (1 − ours − theirs)
   · nextHandChance(give:)`, with (ours, theirs) estimated after the
   refusal's points; the rest of #131/#135's rule as is.
4. **Opening with an órdago**: as today, and only if the lance read beats
   `ours + (1 − ours − theirs) · nextHandChance`.
5. Envites and their answers, the mus and the discards: untouched.

Named statics with doc comments (`outAt`), `goesOutFirst` on
`Knowledge` beside `winChance`, no logic by personality name.

## Canonical decisions (unit tests, if it goes ahead)

1. **The issue's case, answered**: 38–30 to 40, mano with four kings, the
   grande en paso, an envite at pares with a poor hand: **no quiero or
   quiero are both right** (the bot goes out at the grande either way);
   the test pins that it never answers with an órdago and never accepts
   an órdago there. The issue's «says no quiero» as such is not a rule
   this change makes.
2. **Doomed → órdago**: the rivals at 39 and mano, the grande en paso,
   the bot's own hand so poor at grande that `theirs ≥ 0.8` (a hand
   chosen and checked over 20,000 samples), at pares: órdago.
3. **`goesOutFirst`**, exact on stacked hands: in order (the grande before
   the pares), a tie of both pairs reaching the target goes to the first
   lance; `SinDisputa`, `NoQuerido` (only its combinations), `Querido`
   (stake + combinations), punto 1.
4. **No sampling when nothing can go out**: at 0–0 the bot draws exactly
   what it draws today (the decisions pin doesn't move outside the end).

## What must not regress

- ≥ `ref@master` on the same deals to 40 and 30 (lower bound ≥ 50 %);
  not worse against `HeuristicBot`; hands per match not below today's;
  personality orderings in `strategic_bot_test.dart` kept, each beating
  `RandomBot`; drift and `just simulate` green.
- **Pins**: `decisions_pin_test.dart` and `results_pin_test.dart` move
  only where a pinned match reaches such a state; re-recorded and said so.

## Discarded

- **The issue's rule as written** (pass and refuse when out): 49.8–49.9 %.
- **Lower confidence** (`outAt` 0.6) for the issue's rule: worse, 49.8 %.
- **Giving the bot the exact count**: impossible without seeing hidden
  hands; the estimate is the only honest version.

## Open questions for the owner

1. **Is it worth it?** The order of the count decides 6.9 % of the
   matches that reach it, but the bot rarely knows it, and the best rule
   gains 0.3 points (0.5 to 30), partly against a bot blind to the count.
   **Close #134 as measured**, or **take C**?
2. **If C**: is «the rivals already go out, so I órdago with anything» the
   style you want? It is what people do («ya están fuera, órdago»), but it
   doubles órdagos in those hands, and against a player who doesn't count
   the closed lances it wins a match the bot had lost.
3. **The issue's unit test** («no quiero» with a poor hand) doesn't fit
   what is right: anything but an órdago is right there. Change it as in
   canonical decision 1?

## Commands

```bash
flutter test test/bots/strategic_bot_test.dart test/bots/estimate_test.dart
just bot-issue
just arena strategic ref@master
just mirror strategic
just simulate
tool/ci.sh
tool/ci.sh all           # on the pushed head, for local-e2e
```

## Project structure

- `lib/bots/estimate.dart`: `Knowledge.goesOutFirst`.
- `lib/bots/strategic_bot.dart`: `outAt`, the doomed órdago, the órdago
  answer and opening with the closed lances.
- `test/bots/estimate_test.dart`, `test/bots/strategic_bot_test.dart`,
  the pins.
- `docs/ROADMAP.md`: the M6 row and the decision.

## Boundaries

- **Always**: every number through the runner with n and an interval; the
  roadmap in the same PR.
- **Ask first**: another `outAt`; touching envites or their answers.
- **Never**: commit the probe; throwaway runners; the opening rules of
  #132 and #133 beyond the guard above.

## Assumptions

1. El Calculador alone was measured head to head, as in #131–#135.
2. The probe's ground truth counts the closed lances exactly as
   `countHand` does; later lances of the hand never change who goes out
   first, only an accepted órdago or a «no quiero» paid at once can.
