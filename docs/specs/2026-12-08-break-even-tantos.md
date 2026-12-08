Status: draft

# The tantos of pares, juego and punto in the break-even (#137)

## Objective

Answering an envite, `StrategicBot` accepts when its read beats a
break-even. That break-even adds the tantos of the lance's combinations as
constants: 2 at pares, 4 at juego, 0 at the punto. #137 asks for the tantos
the table really holds instead. This spec checks the premise against
`docs/RULES.md`, measures how wrong the constants are and how often that
changes a decision, and measures three fixes.

**Findings in one paragraph.** The constants are wrong, always in the same
direction: too low, so the break-even is too high and the bot refuses
envites it should accept. At the punto it is 0 instead of 2. But **the error
never reaches a decision between bots**: every envite a bot says is 2 (and
raises are of 2), where the break-even is at most 0.25, and the floor of #93
(`callFloor` 0.3, moved by boldness) or the partner's margin (`clearAccept`
0.6) always decides instead. Every fix plays exactly the same matches as
`master`, to 40 and to 30, for all four personalities: 50.0 % with an
interval of zero width, every deal split. The break-even only decides
against envites of 4 or more at the punto and of about 10 at pares and
juego (5 for the bolder personalities): envites only a person makes today.
Against `RandomBot`, which envida 2 to 10, no fix moves the win rate by more
than 0.1 points. **Recommendation: no change now; fold the fix into #141**
(bots that size their envites), where bigger envites make it decide and
measurable.

## The rule, checked against `docs/RULES.md`

The code (`lib/bots/strategic_bot.dart`, `_answer`):

```dart
final combinations = switch (lance) {
  Lance.pares => 2.0,
  Lance.juego => 4.0,
  _ => 0.0,
};
final breakEven = (stake - envite.noQuieroPoints) / (2 * stake + combinations);
```

With `p` the chance of winning the lance, `S` the stake, `nq` what a «no
quiero» pays (R-ENV-6), `Cu` and `Ct` the tantos of the combinations our
pair and theirs score if they win the lance (R-REC-3 to R-REC-5):

- **Quiero**: win `S + Cu`; lose `S + Ct` to the rivals.
- **No quiero**: the rivals take `nq` at once, and at pares, juego and punto
  the tantos of their combinations in the count (R-ENV-6): `nq + Ct`.

Accepting is better when `p·(S + Cu) − (1 − p)·(S + Ct) > −(nq + Ct)`, that
is when

    p > (S − nq) / (2S + E[Cu + Ct | we win])

So `combinations` is right in form; what it should hold is **the tantos of
both pairs' combinations, in the deals where we win** — not only our own
hand and our partner's, as the issue proposes: the rivals' tantos cancel in
the numerator but not in the denominator.

What the constants get wrong:

| Lance | Constant | Right value | Error |
|---|---|---|---|
| Pares | 2 | every player's pares at the table: 1 par, 2 medias, 3 duples (R-REC-3); at least 2 when both pairs play the lance | too low unless both pairs hold exactly one par |
| Juego | 4 | every player's juego: 3 la 31, 2 any other (R-REC-4); at least 4 | too low unless both pairs hold exactly one juego that isn't 31 |
| Punto | 0 | 2: the winner of a querido punto takes the stake + 1, the winner of a refused one takes 1 more in the count (R-REC-5), so whoever wins scores 1 on top | always 2 too low |
| Grande, chica | 0 | 0 | right |

The constants are never too high: the break-even is always overstated, and
the bot refuses more than the arithmetic says.

## How often the constants are wrong (`master`, 158a0e4)

A prototype probe in `MirrorTally` (not committed) recorded every answer to
an envite (not an órdago) and, from the four hands at the end of the hand,
the tantos the table really held. 20,000 mirror matches of each
personality, to 40, seeds from 0. Answers split by whether the answerer's
partner could still answer after it: the first of two answerers decides on
`max(breakEven, clearAccept)`, and since the break-even of a bot's envite is
at most 0.25, `clearAccept` (0.6) always wins there. El Calculador:

| Lance | Last answers per match | Accepted | Table tantos ≠ constant | Mean excess | Break-even drop, mean | Drop ≥ 0.05 |
|---|---|---|---|---|---|---|
| Pares | 3.90 | 25.8 % | 79.5 % | +1.57 | 0.031 | 20.2 % |
| Juego | 1.25 | 25.6 % | 85.4 % | +1.78 | 0.021 | 1.9 % |
| Punto | 0.79 | 17.2 % | 100 % | +2.00 | 0.082 | 96.3 % |

Excess over the constant at pares: 0 in 20.5 % of answers, +1 33.2 %, +2
24.5 %, +3 14.8 %, +4 5.4 %, more 1.8 %; at juego +1 42.2 %, +2 14.3 %, +3
15.3 %, +4 9.0 %, more 4.7 %. The other personalities and the target of 30
land within a few points of these (pares 77.7–80.9 % wrong, mean +1.48 to
+1.64; juego 78.2–89.1 %, +1.55 to +1.94; punto always +2).

**So the premise holds: four answers in five rest on a wrong break-even.**
Whether any of them changes is the next section.

## Why no answer changes between bots

The last answerer accepts when its read is above
`breakEven − 0.04 − 0.25·d` **and** at least the floor `0.3 − 0.3·d` (0.4 −
0.3·d when raised over its own envite, #93), with `d` = boldness − 0.5.
The break-even only decides when it lies above the floor, at
`breakEven ≥ 0.34 − 0.05·d` (0.32 for La Temeraria, 0.355 for El Prudente).

Every bot envite is 2 (`minEnvido`) and a team says at most two (#75):

| On the table | `nq` | Break-even, constant 0 | with any constant |
|---|---|---|---|
| Envite of 2 | 1 | 0.25 | ≤ 0.25 |
| Raised to 4 | 2 | 0.25 | ≤ 0.25 |
| Raised to 6 | 4 | 0.17 | ≤ 0.17 |

0.25 is below every personality's bar, and the fixes only lower it: **no
decision between bots can change**, whatever the combinations hold. The
measurements agree to the deal.

### Where it would decide

Thresholds of the last answerer to an opening envite of `S` (a person's:
the table offers 2, 5, 10 or any amount), constant → right value, with
typical table tantos (pares 4, juego 6):

| | Punto, `S` = 4 | Punto, 5 | Punto, 10 | Pares, 10 | Juego, 10 |
|---|---|---|---|---|---|
| El Prudente | 0.41 → 0.39 | 0.435 → 0.39 | 0.485 → 0.444 | 0.444 → 0.41 | 0.41 → 0.39 |
| El Calculador | 0.335 → 0.30 | 0.36 → 0.30 | 0.41 → 0.369 | 0.369 → 0.335 | 0.335 → 0.306 |
| El Farolero | 0.285 → 0.24 | 0.31 → 0.243 | 0.36 → 0.319 | 0.319 → 0.285 | 0.285 → 0.256 |
| La Temeraria | 0.235 → 0.18 | 0.26 → 0.193 | 0.31 → 0.269 | 0.269 → 0.235 | 0.235 → 0.206 |

At pares and juego the right value only matters from an envite of 10 (5 for
El Farolero and La Temeraria); at the punto from 4.

## Variants, measured

Each a prototype of `_answer`, through `tool/eval.dart`, 20,000 matches a
run (10,000 duplicate pairs in the arena), seeds from 0:

- **full**: the right value. `Knowledge.winChance` also adds up, in the
  same sampled deals and with the same random draws, the tantos of the four
  hands at the lance, and keeps their mean over the deals this seat's pair
  wins (over all of them if it wins none). Own hand exact, the other three
  from the estimate, which agrees with their declarations and señas.
- **own**: own hand exact, everyone else at the minimum: pares own + 1,
  juego own + 2, punto 2.
- **punto**: only the punto fixed (2), pares and juego as today.

| Run | `master` | full | own | punto |
|---|---|---|---|---|
| vs `ref@master`, to 40, El Calculador | — | 50.0 % (50.0–50.0), 10,000 of 10,000 deals split | 50.0 % (50.0–50.0), all split | not run: same proof |
| vs `ref@master`, to 30 | — | 50.0 % (50.0–50.0) | | |
| El Prudente, El Farolero, La Temeraria vs their own `ref@master` | — | 50.0 % (50.0–50.0) each | | |
| vs `HeuristicBot` | 65.0 % (64.4–65.6), #157 | 65.0 % (64.4–65.6) | | |
| Mirror to 40, hands / tantos a hand | 8.70 / 7.95 | 8.70 / 7.95 | | |
| Mirror to 30 | 6.44 / 7.86 | 6.44 / 7.86 | | |
| Acceptance (mirror, last answerer): pares / juego / punto | 25.8 / 25.6 / 17.2 % | identical | | |

The mirror tallies of full are identical to `master`'s for every
personality, to the last counter. own and punto lower the break-even less
than full, so the same proof covers them; own against `ref@master` was run
and splits every deal too.

**Against `RandomBot`**, which envida 2 + 0…8 and so reaches the thresholds
above (20,000 matches each, same seeds; `RandomBot` accepts about half):

| Personality | `master` | full | own | punto |
|---|---|---|---|---|
| El Calculador | 86.9 % (86.4–87.4) | 86.9 % (86.4–87.3) | 86.9 % (86.4–87.4) | 86.9 % (86.4–87.4) |
| El Prudente | 87.0 % (86.5–87.4) | 87.0 % | 87.0 % | 87.0 % |
| La Temeraria | 86.8 % (86.3–87.2) | 86.7 % | 86.8 % | 86.8 % |
| El Farolero | 86.5 % (86.0–87.0) | 86.5 % | 86.5 % | 86.5 % |

Acceptance moves by at most 0.1 points (El Calculador 15.8 % → 15.9 % with
full). Even against random bets of up to 10, the decisions the fix changes
are too few and too close to the bar to show.

## Recommendation

**No change now; carry the fix into #141.** The arithmetic is wrong and the
fix is small, but today it is dead code for every match bots play among
themselves and invisible against `RandomBot`. Its only effect would be on
answers to a person's envites of 4 or more at the punto and about 10 at
pares and juego, which nothing here can measure, and there two things pull
against it:

- **The read is overconfident** (#103: a read of 0.45 won about 11 % of the
  time before `betSignal` went to 0.18), which is why the floor of #93
  exists. Lowering the bar against big envites goes the way #93 closed.
- **A big envite says the same as a small one** to the bot: `betSignal` is
  0.18 per envite whatever its size. A correct break-even against a 10 with
  a read that ignores the 10 is not obviously better play.

#141 (bots that size their envites) changes both: bot envites of 5 or 10
make the break-even decide between bots, so the fix becomes measurable on
paired seeds, and the size of an envite has to enter the read there anyway.
The right value (full) is the version to carry: own-hand-only (own) and
punto-only (punto) are approximations of it at no saving in code.

## If the owner prefers to ship the fix now (alternative)

1. `Knowledge.winChance` returns, besides the chance, the mean tantos of
   the four hands at the lance over the deals this pair wins (2 at the
   punto, 0 at grande and chica), from the same samples and random draws.
2. `_answer` uses it as `combinations`.
3. Canonical decisions, unit tests (`test/bots/strategic_bot_test.dart`),
   El Calculador answering last, hands built from explicit cards:
   - At the punto, against an envite of 5 (`nq` 1), with a hand whose read
     lands in 0.30–0.36: accepts; on `master` it refuses.
   - At pares, holding duples of kings, against an envite of 10, with a read
     in 0.34–0.36: accepts; on `master` it refuses.
   - Against an envite of 2, at any lance and read, the same answer as
     `master` (the floor decides).
   - Grande and chica: unchanged at any stake.
4. Must not regress: `decisions_pin_test.dart` and `results_pin_test.dart`
   unchanged (no bot decision moves); `matchChance` not refitted; ≥ 50 %
   against `ref@master` (exactly 50.0 % expected); against `HeuristicBot`
   65.0 %; personality orderings kept.
5. `docs/ROADMAP.md`: the M6 row and a decision entry.

The issue's done criterion «with duples of kings, accepts an envite of 2 at
pares that it refuses today at the same read» can't be met by any version:
against an envite of 2 the floor decides.

## Discarded

- **Own hand plus the partner's estimate, rivals left out** (the issue's
  wording): it misreads the formula. The rivals' tantos belong in the
  denominator as much as ours.
- **Lowering `callFloor` so the fix shows between bots**: a different
  change (#93's), which #157 measured the other way: accepting more envites
  loses and shortens matches.

## Open questions for the owner

1. **Close #137 and carry the right break-even into #141** (recommended),
   ship it now as a correctness fix that changes nothing measurable, or
   close it without change?
2. If it goes to #141: add there that an envite's size should move the read
   (today every envite costs 0.18, a 10 as much as a 2)?

## Boundaries

- Always: measurements through `tool/eval.dart`, 20,000 matches, one at a
  time; tests first.
- Ask first: `callFloor`, `clearAccept`, `betSignal` or any other constant.
- Never: change the floor to make this fix measurable.
