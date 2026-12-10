Status: draft

# Órdagos at juego (#158)

## Objective

#158 says the bots accept órdagos at juego that the thrower wins 97 % of the
time (El Calculador, `812d0af`), so those acceptances give matches away, and
asks for a rule that stops it without making the bots fold to every órdago
at juego. Those numbers predate #138, #140 and #141. Re-measured on `master`
(`ceb421e`), **the problem is still there, for every personality and both
targets, but fixing it is worth at most 0.1 points against the bot before,
and every fix measured opens a hole of 1–7 points to a player who órdagos at
juego with any juego.** The recommendation is to close #158 without a
change, and to look at the two things the measurements turned up (below,
«Follow-ups»).

## Evidence on `master`

All through the runner. Mirror matches: 20,000 per personality and target,
seeds from 0. Arenas: 10,000 duplicate pairs (20,000 matches), the interval
from the pairs (#151). Breakdowns from a prototype probe in `MirrorTally`
(the answer's read, `nextHandChance`, whether the thrower was in
desperation, every hand at the end), not part of any change.

### Accepted órdagos by lance

All eight mirror runs together (four personalities, to 40 and to 30, 160,000
matches): the thrower wins an accepted órdago at grande 47.7 % (47.1–48.3)
of 28,493, chica 46.2 % (45.5–46.8) of 23,326, pares 52.1 % (51.3–52.9) of
15,324, punto 56.8 % (55.2–58.3) of 4,148, and **juego 95.4 % (94.9–95.9)
of 5,941**.

Per run, at juego:

| Personality | Target | Accepted | Won by the thrower | Hands per match |
|---|---|---|---|---|
| El Calculador | 40 | 757 | 95.8 % (94.1–97.0) | 8.697 |
| El Calculador | 30 | 762 | 94.0 % (92.0–95.4) | 6.425 |
| El Prudente | 40 | 796 | 97.1 % (95.7–98.1) | 8.705 |
| El Prudente | 30 | 833 | 95.9 % (94.4–97.1) | 6.427 |
| La Temeraria | 40 | 682 | 95.7 % (94.0–97.0) | 8.631 |
| La Temeraria | 30 | 637 | 94.0 % (91.9–95.6) | 6.379 |
| El Farolero | 40 | 730 | 95.1 % (93.2–96.4) | 8.537 |
| El Farolero | 30 | 744 | 95.4 % (93.7–96.7) | 6.311 |

### Who accepts, and with what

The 5,941 accepted órdagos at juego, by why they were accepted (all eight
runs):

| Answer | Answers | Accepted | Acceptor's pair wins |
|---|---|---|---|
| **Credible**: the thrower not in desperation (#133), answered alone | 20,737 | 3,263 | 0.1 % (0.0–0.2) |
| Credible, with the partner still to answer | 2,016 | 308 | 0.0 % (0.0–1.2) |
| **Forced**: the «no quiero» would give the rivals the match (#129) | 1,835 | 1,835 | 0.0 % (0.0–0.2) |
| Thrower in desperation | 28,875 | 535 | 50.5 % (46.2–54.7) |

- **A credible órdago at juego is always thrown with the winning hand.** Of
  22,753 answers to one, the answering pair held the best juego 0.1 % of the
  time. A bot opens with an órdago, out of desperation, only on a lance read
  of 0.95 − 0.15·boldness (0.80–0.89) or, leading, more (#132). At juego the
  hand that wins is known far better than at grande: that read means la 31
  with nobody likely ahead of it. The thrower held la 31 in 98.8 % of the
  credible órdagos accepted.
- **Forced acceptances are 31 % of the problem and are right**: refusing
  loses the match outright, accepting at least shows the cards.
- **Desperate órdagos are answered well**: accepted 1.9 % of the time and
  won half of those.
- The credible acceptances (3,571): the acceptor held la 31 in 68 %, 32 in
  15 %, 40 in 7 %, and 33–37 in the rest; its pair was mano in 26 %. By its
  lead: −14…−5 58 %, ≤ −15 23 %, −4…4 19 %; never ahead. Alone 91 %, with
  the partner still to answer 9 %.

### Why the read says accept

Answering, `_answer` compares `credibleRead = read − ordagoSignal` with
`nextHandChance(give: noQuieroPoints)`:

- **The lance read is too high against these throwers.** The acceptor's
  chance before the discount was 0.55–0.75 in 71 % of credible acceptances
  (la 31 behind the thrower, or 32): `Knowledge` deals the thrower a hand at
  random, among those that justify its declarations and earlier pasos and
  envites (#138). The órdago of the lance being answered is left out of the
  deal by design, to `ordagoSignal`.
- **`ordagoSignal` 0.3 is the same for every lance.** It makes the read
  calibrated where it decides at grande, chica, pares and punto (#135: the
  thrower wins 46–57 % of what is accepted there), but at juego a read of
  0.3–0.45 after the discount wins 0 %.
- **Refusing is worth little to these acceptors**: `nextHandChance` was
  0.05–0.25 in 77 % of them, a pair behind near the end. Accepting won
  0.060 of the matches (El Calculador, to 40); refusing would have left
  about 0.23. Over the eight runs: 0.04–0.09 against 0.21–0.27.
- **Not the partner margin** (`clearOrdago`): 9 % of the acceptances, all
  lost the same way. **Not #138's filter**: it doesn't touch the órdago of
  the lance being answered.

### What it costs

Matches lost by these acceptances are matches the acceptor was mostly
losing anyway (refusing ≈ 0.23). Never accepting a credible órdago at juego
(signal 1.0) wins 50.1 % (50.0–50.1) against `ref@master`: **the most a
fix of the answer can gain is about 0.1 points.**

## Exploits against `master`

A copy of `StrategicBot` that opens the juego with an órdago on its own rule
and otherwise plays as `StrategicBot`, against `strategic`, 20,000 matches
each; the exploit's win rate (95 % interval from the pairs):

| Exploit | vs El Calculador | vs El Farolero |
|---|---|---|
| Órdago at juego with la 31, any score (the issue's) | 50.3 % (50.0–50.6) | 50.2 % (49.9–50.5) |
| Órdago at juego with any juego, any score | **51.5 % (50.9–52.0)** | **50.9 % (50.4–51.4)** |
| Bluff: órdago at juego 30 % of the time on a read below 0.35, any score | 50.6 % (50.3–51.0) | 50.5 % (50.1–50.9) |
| Any juego, only with some pair within 10 of the target | 49.5 % (49.2–49.8) | 49.2 % (49.0–49.5) |
| Bluff, only with some pair within 10 | 50.0 % (49.9–50.2) | 49.9 % (49.7–50.0) |

The issue's exploit (la 31 at any score) barely gets paid. Órdagos at juego
with any juego do, but **early in the match**, not near the end: bots never
throw an órdago with both pairs further than 10 from the target, so the
answer to one there has never been measured bot against bot. Early, refusing
is worth about 0.5 and the discounted read seldom beats it: the bots fold
and pay a tanto each time.

## Prototypes (measured, not committed)

Knobs on the answer to an órdago at juego from a pair not in desperation;
everything else as `master`. Against `ref@master` on the same deals; the
exploits against the prototype itself.

| Variant | vs `ref@master` (40) | Credible accepted (Calculador, 40) | Any juego, any score | Any juego, near the end | Bluff, any score | La 31 |
|---|---|---|---|---|---|---|
| `master` | — | 16.3 % | 51.5 % | 49.5 % | 50.6 % | 50.3 % |
| signal 0.5 | 50.0 % (50.0–50.1) | 5.6 % | | | | |
| **signal 0.7** | 50.1 % (50.0–50.1) | 0.3 % | **58.8 % (58.3–59.2)** | | 51.8 % (51.4–52.2) | 49.8 % (49.5–50.1) |
| never accept (1.0) | 50.1 % (50.0–50.1) | 0.0 % | | | | |
| signal 0.7, only near the end | 50.1 % (50.0–50.1) | 0.3 % | 53.7 % (53.2–54.2) | 51.8 % (51.6–52.1) | 51.0 % (50.6–51.4) | 50.3 % (50.0–50.6) |
| refuse unless holding la 31, only near the end | 50.0 % (50.0–50.0) | 10.8 % | 52.1 % (51.6–52.6) | 50.1 % (49.9–50.4) | | |
| refuse unless holding la 31 | 50.0 % (50.0–50.0) | 10.8 % | 53.1 % (52.6–53.7) | | 51.0 % (50.6–51.4) | 50.2 % (49.9–50.5) |
| thrower dealt la 31 in the estimate, no signal | 49.9 % (49.9–50.0) | 16.1 % | | | | |

Signal 0.7 against El Farolero's exploits: any juego 57.3 % (56.8–57.7),
bluff 51.6 % (51.2–52.0), la 31 49.7 % (49.4–50.0).

**Signal 0.7, full set** (the only one measured on everything):

- Against `ref@master`, each personality against its own, to 40 / to 30:
  El Calculador 50.1 % / 50.0 %, El Prudente 50.1 % / 50.1 %, La Temeraria
  50.1 % / 50.0 %, El Farolero 50.0 % / 50.1 %; every interval 50.0–50.1.
- Against `HeuristicBot` 66.4 % (65.8–67.0), as `master`.
- Mirror hands per match go up 0.01–0.02: El Calculador 8.714 (8.697) and
  6.440 (6.425), El Prudente 8.722 (8.705) and 6.443 (6.427), La Temeraria
  8.649 (8.631) and 6.395 (6.379), El Farolero 8.555 (8.537) and 6.326
  (6.311). Ended by an accepted órdago 45.2 % against 47.1 % (El
  Calculador, 40).
- The strict drift check of `matchChance` passes to 40 and to 30.

What each variant shows:

- **A bigger signal at juego** stops the losing acceptances (0.3 % accepted
  at 0.7, none lost that wasn't forced) and gains its 0.1 points, but a bot
  that órdagos at juego with any juego wins 57–59 %: it is refused almost
  always and collects a tanto every hand it has juego.
- **Only near the end** (where bots' own credible órdagos happen) keeps the
  early answers as they are, and the hole shrinks to 51.8 % near the end and
  53.7 % at any score, still worse than `master`'s 49.5 % and 51.5 %.
- **Refusing unless holding la 31** removes a third of the losing
  acceptances (those with 32 or less) and gains nothing (50.0 %); any juego
  still wins 53.1 %. Only near the end it is the one variant that leaves
  the near-the-end exploit about even (50.1 %, 49.5 % today), but still
  gains nothing and lets any juego at any score win 52.1 % (51.5 % today).
- **Dealing the thrower la 31** (a filter in `Knowledge` like #138's, for the
  órdago being answered, keeping 5 % of other hands) lowers the read, but
  with no signal on top the acceptor still calls with a read of 0.1–0.3
  against refusals worth less, and loses every time. It also can't tell
  where the acceptor's own 31 sits against the thrower's: the órdago says
  «la 31 with nobody ahead», which only the thrower can know.

The trade-off is structural. With la 31 behind the thrower, accepting loses
against a bot's órdago and wins about two times in three against a player
who órdagos with any juego. No answer that only looks at the cards and the
score is right against both, and the bots can't tell them apart.

## Recommendation

**Close #158 without a change**, with this spec as the evidence. The 95 % is the honest
price of the bots' own órdagos at juego being near certainties; their
answer is tuned for looser throwers, as people are (Ludoteka: the thrower
wins 20.7–33.3 % of accepted órdagos by lance, and people throw 16.1 % of
their órdagos at juego against the bots' 7.7 %). Fixing it is worth 0.1
points at most and costs 1–7 points against a simple exploit (the exploit's win rate against `master` and against the fix).

## Alternatives for the owner

1. **Close without a change** (recommended).
2. **Signal 0.7 at juego, only near the end** (`juegoOrdagoSignal`): the bot
   stops giving away matches it was mostly losing; matches 0.02 hands
   longer; +0.05 points; but a player who órdagos at juego with any juego
   near the end beats it 51.8 % (49.5 % today), 53.7 % at any score (51.5 %).
3. **Signal 0.7 at juego everywhere**: the same gain; the any-juego exploit
   wins 57–59 %. Not recommended.

## Follow-ups (each its own issue, if the owner wants)

- **Early órdagos at juego are farmed.** A bot that órdagos at juego with
  any juego at any score beats today's bot 51.5 % (50.9–52.0); limited to
  the end of the match it loses (49.5 %). Bots never throw early órdagos, so
  their answer to one has never been measured against a thrower that does.
  People do.
- **The bots' own órdago at juego is too transparent.** They throw 7.7 % of
  their órdagos at juego, people 16.1 %; they win 95 % of those accepted,
  people 20–33 % by lance. A wider órdago at juego (la 31 more often, some
  bluffs) would make their órdagos say less, which is what would make
  calling them right. That is the thrower's side, not this issue's.

## Decision (decided by the measurements)

By the criteria of this milestone (not worse than `ref@master` on the same
deals for any personality, to 40 and to 30; not worse against
`HeuristicBot`; no personality's mirror matches shorter by more than 0.05
hands; not exploitable by the bots above; among those that pass, the one
that plays most like people), **no variant passes**:

- Signal 0.5, 0.7, 1.0 and 0.7 only near the end pass the first three, but
  the any-juego exploit beats each of them more often than it beats
  `master` (53.7–58.8 % against 51.5 %; near the end 51.8 % against
  49.5 %).
- Refusing unless holding la 31, everywhere or only near the end, gains
  nothing (50.0 %) and the any-juego exploit still does better than against
  `master` (53.1 % and 52.1 % against 51.5 %).
- Dealing the thrower la 31 in the estimate loses (49.9 %).

So #158 closes without a change, with this spec as the evidence. The spec
stays a draft on `feat/158-ordago-at-juego`, as #137's and #139's did. The
two follow-ups above are left for the owner to open.

## Canonical decisions (unit tests, had alternative 2 been taken)

- Near the end, behind −14…−5, a credible órdago at juego (thrower not in
  desperation) answered with la 31 not mano and a lance read of 0.7:
  «no quiero».
- The same órdago with both pairs further than 10 from the target: as today.
- The same with the «no quiero» giving the rivals the match: «quiero»
  (#129).
- An órdago at juego from a pair in desperation: as today.
- An órdago at grande, chica, pares or punto: as today (`ordagoSignal` 0.3).

## Must not regress (had alternative 2 been taken)

- Not worse than `ref@master` on the same deals, for every personality, to
  40 and to 30; against `HeuristicBot` not below 66.4 % (65.8–67.0).
- Hands per match not lower by more than 0.05 for any personality.
- The exploits above no worse than in the table.
- The strict drift check of `matchChance` passes to 40 and to 30.
- `test/bots/decisions_pin_test.dart` and `results_pin_test.dart` move only
  by re-recording in the same PR.

## Sources (web check, 2026-12-10)

- Ludoteka (`https://www.ludoteka.com/mus-en.html`): rules only; the issue's
  figures on accepted órdagos come from its rated games.
- Paperblog, «Las jugadas maestras del mus»
  (`https://es.paperblog.com/las-jugadas-maestras-del-mus-2377323/`): a
  level or trailing pair whose two players speak before the rival postre
  may órdago at juego with any hand, and a rival mano seldom accepts it even
  with la 31; never when the match favours you. The postre with la 31
  accepts. That is the any-juego órdago the exploit plays, as a known human
  tactic.
- cardrulesplus (`https://cardrulesplus.com/es/games/mus/`): keep the
  órdago for an almost certain lance or a score that justifies it.
- mus.las40.es (`https://mus.las40.es/rules/`), pagat, Wikipedia: rules.
- No source gives how often an órdago at juego should be accepted, with
  which hands by position, or any statistics beyond Ludoteka's. A «Tratado
  de mus» PDF and a gsmspain forum thread couldn't be read.
