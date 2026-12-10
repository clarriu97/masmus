# Roadmap and project state

The entry point for anyone (human or agent) picking up the project: where it
stands, what was decided and why, and what comes next. Loaded into every
Claude Code session through `CLAUDE.md`. **Keep it current**: the pull request
that finishes a milestone, makes a decision or changes where something lives
updates this file too.

GitHub is the source of truth for tasks: issues, milestones and PRs in
`clarriu97/masmus`. This file summarizes and links; it never duplicates issue
bodies.

```bash
gh issue list --milestone "M1 · Reglas y motor"   # open work of a milestone
gh issue view <n>                                 # full scope of an issue
gh pr list                                        # anything in flight
gh run list --branch master --limit 3             # CI health on master
```

## Product

Más Mus: Mus, the Spanish card game, on the phone. You and a bot partner
against two bot rivals, offline, no accounts, no data leaving the device.
iPhone and Android phones, portrait, Spanish first. Owner: Carlos Larriu
(`clarriu97`). Who plays it, what they need and the v1 scope:
`docs/PRODUCT.md`.

## Phases and milestones

| Milestone | Status | Issues, in order | What it delivers |
|---|---|---|---|
| M0 · Cimientos | ✅ done | #1 #2 #3 #4 | Agent guide, roadmap, skills, secrets out of git, reproducible CI, protected `master`, legacy cleanup, the v1 plan |
| M1 · Reglas y motor | ✅ done | #11 #12 #13 #14 #15 #16 #17 | Rules spec (`docs/RULES.md`), a deterministic engine tested against it and thousands of simulated matches, a controller that owns the turns; the current table plays by the correct rules and the legacy engine is gone |
| M2 · Producto y diseño | ✅ done | #18 #19 #20 #21 | Flows and wireframes of v1, visual direction and design system, own Spanish deck, name, icon and splash |
| M3 · Mesa jugable | in progress (#22 → #30 done; the owner's first playtest, #31, asked for #77 #78 #79) | #22 … #31, #77 … #79 | The whole match redesigned on the new engine: start, table, bets, discards, the count with every hand shown, end of match, exit and resume, settings and help; playtest with Mus players |
| M4 · Bots y señas | ✅ done | #32 … #37, #103 | Bot arena, sensible mus/discards/bets, señas between partners, a partner who plays with you, personalities |
| M5 · Calidad de lanzamiento | ✅ done | #38 #39 #40 #41 | Accessibility, motion and sound, release configuration, e2e in CI with the local gate and the Release workflow |
| M6 · Bots: el final de la partida | ✅ done (#129 #130 #131 #132 #133 #135 #138 #140 #141 #147 #151 #157 #165 done; #134 #136 #137 #139 #142 #158 #159 closed without a change) | #129 … #142, #147, #151, #157 … #159, #165 | Bots that play the end of a match the way people do: the score in their bets, órdagos and cuts |
| Fase 2 · Publicación | planned | #42 #43 #44 #45 | Store accounts and betas, closed beta with Mus players, store listings and privacy, business model |
| Post-v1 | backlog | #46 | Online with friends, catching señas, vacas and regional variants, statistics, tutorial, languages… |

**Order of work:** #11 (rules spec) and #18 (wireframes) first, because both
need the owner's review; while they are reviewed, the engine (#12 → #17).
Then the design system, deck and identity (#19 → #21), the table (M3), the
bots (M4; it can start once #15 and #17 are in if M3 is waiting on a
review), quality (M5) and publication.

**Next step:** phase 2, publication (#42 → #45): store accounts and
betas, a closed beta with Mus players, store listings with the site and
its privacy page, and the business model. The owner keeps playtesting on
his iPhone (#31). Work one issue per branch and PR, following
AGENTS.md → Workflow.

**Open questions for the owner** (details in `docs/PRODUCT.md`): señas in v1
or right after; business model; languages at launch; license.

## Decisions (newest first)

- **2026-12-10 · #159 measured and closed without a change; M6 is
  done.** The bots give mus 0.11 times a hand, people 0.34. Played out
  both ways at every mus decision of 4,000 mirror matches, a mus costs
  whoever gives it in every band of hands but the weakest, which already
  give mus 99 % of the time. So by their own play the bots cut rightly:
  a cut is read as a good hand (#97), in mus corrido the cutter becomes
  mano, and a mus adds tantos. Only the pair far behind gains by a mus,
  and its rivals, the leader, want to cut.
  - **Every way of giving mus more shortens matches**: about 5 hands per
    extra round of mus a hand.
  - **The ways that let a mus happen more lose**: the first to speak
    giving mus more, 49.7 % against `ref@master` (0.144 mus, 8.57 hands
    against 8.70); mixing in the middling band, 49.5 % (0.174, 8.43).
  - **The pair behind giving mus** with almost anything: 49.7 % (0.146,
    8.52).
  - **Reading who said mus** is a better estimate, not more mus: +0.2,
    inside the interval. Left as a finding, with #139's cards asked for.

  Spec with every table: `docs/specs/2026-12-10-mus-frequency.md`.
- **2026-12-10 · #158 measured and closed without a change.** Accepted
  órdagos at juego are won by the thrower 95 %. The bots throw them only
  with a near-certain hand when not in desperation, and the acceptors
  were behind near the end, mostly losing anyway: never accepting one
  wins 50.1 % against `ref@master`. Every fix (a bigger signal at juego,
  refusing without la 31) is easier to exploit than `master` by a rival
  who órdagos with any juego. Left for later: early órdagos at juego, which
  bots never throw, were never measured bot against bot (such a rival
  beats `master` 51.5 %). The draft spec is on `feat/158-ordago-at-juego`;
  the numbers, in the closing comment.
- **2026-12-10 · #142 researched and closed without a change.** A bot
  needn't know the juegos won. Each juego starts at 0–0, so winning this
  juego is what wins the match, and `matchChance` already plays for it.
  The only thing that carries over is who speaks first in the next mus
  corrido: measured with `just refit`, it is worth less than 0.7 points of
  a juego (49.5 % to 40, 50.3 % to 30). No source advises playing by the
  juegos won. `SeatView` stays without `games`; the reasoning is in the
  closing comment.

- **2026-12-10 · The bots size their envites, and answer them by their
  size (#141).** Every envite was 2. No source gives a sizing rule (the
  advice is to vary it so it tells nothing), and the answer decided
  everything: today's answerer accepted a 10 with the reads it accepted a
  2 with, so big envites on strong cards beat it (53.4 %). Spec:
  `docs/specs/2026-12-10-envite-sizing.md`. The owner chose both changes,
  in one PR:
  - **The answer**: each rival envite of S takes `betSignal` + 0.06 ·
    log₂(S/2) off the read (a 5 0.32, a 10 0.38: the minimax of four sizing
    styles), and the break-even counts the tantos of both pairs'
    combinations over the deals the answerer's pair wins (#137's finding).
    Alone it plays exactly as `master` (50.0 %, 0.0 wide; pins untouched):
    between bots every envite was 2.
  - **The sizing**: opening a lance, an envite of 5 instead of 2 one time
    in ten, for strong reads (≥ 0.9) and bluffs alike, so size is no tell;
    raises and the envite one tanto short of the target stay 2. Never 10,
    never what is left: every sizing measured that sizes more often
    shortens matches. The same share for every personality.
  - **Measured** against the bot before (`ref@master`), 20,000 matches
    each, same deals, to 40 and to 30: El Calculador 49.8 % (49.4–50.3)
    and 50.1 % (49.7–50.5), El Prudente 50.3 % (49.9–50.7) and 50.1 %
    (49.7–50.5), La Temeraria 49.9 % (49.5–50.3) and 50.0 % (49.6–50.4),
    El Farolero 49.9 % (49.5–50.4) and 49.8 % (49.3–50.2). Against
    `HeuristicBot` 66.4 % (65.8–67.0), the bot before 66.3 % (65.7–67.0).
  - **Matches** (mirror) get 0.01–0.05 hands shorter, as the owner
    accepted: El Calculador 8.70 against 8.72 to 40, 6.42 against 6.44 to
    30; El Prudente 8.71 (8.73), 6.43 (6.44); La Temeraria 8.63 (8.66),
    6.38 (6.39); El Farolero 8.54 (8.59), 6.31 (6.34).
  - **Sizes**: 4.3–5.0 % of the envites that open a lance are 5. Accepted
    10.9 % of the time against 18.6 % for a 2 (El Calculador), 7.5–16.6 %
    across personalities; an accepted envite is worth 2.00–2.16 tantos at
    2 and 5.00 at 5. `just mirror` now gives this by size, with the share
    of bluffs.
  - **`matchChance` to 30 refitted**: a 0.717, m 0.095 (a had left its
    interval and the strict drift check to 30 failed); 40 unchanged. The
    strict drift check now passes to 40 and to 30.
  - **Pins** re-recorded with the sizing; the answering commit leaves
    them as they were. The eval cache missing files named with digits
    (found here) is #165.

- **2026-12-09 · Whoever speaks after pasos bluffs more (#140).** Those
  who passed seldom hold enough to call: after three pasos the bots refuse
  84–94 % of bluffs, and each earned about 1.6 tantos more than passing.
  Now `StrategicBot` multiplies its bluff chance by one plus the pasos said
  before in the lance (×2, ×3, ×4), never above `bluffCap` 0.35. **The
  mano is left alone**, against the issue's text: fewer bluffs as mano
  lost for every setting measured (49.7–49.9 %), since its random bluffs
  earn their keep. The owner chose this variant with the cap at 0.35 over
  no cap (El Farolero 52.8 %, but a rival who always calls beat it) and a
  rise for the last speaker only (smaller gains). Spec:
  `docs/specs/2026-12-09-bluff-by-position.md`.
  - **Measured** against the bot before (`ref@master`), 20,000 matches
    each, same deals, to 40 and to 30: El Calculador 51.1 % (50.8–51.4)
    and 50.8 % (50.6–51.1), El Prudente 50.3 % (50.1–50.5) and 50.2 %
    (50.1–50.4), La Temeraria 50.9 % (50.6–51.2) and 50.8 % (50.6–51.1),
    El Farolero 51.4 % (51.1–51.7) and 51.3 % (51.1–51.6). Against
    `HeuristicBot` 66.3 % (65.7–67.0), the bot before 65.2 % (64.5–65.8).
  - **Not exploitable**: against a rival who always calls the last
    speaker's envite after pasos, El Calculador wins 50.7 % and El Farolero
    49.9 % (49.5–50.3); against one who always refuses, 50.3 % and 50.7 %.
  - **Matches** (mirror): 8.72 hands against 8.74 to 40, 6.44 against 6.45
    to 30; El Prudente 8.73 (8.73), La Temeraria 8.66 (8.69), El Farolero
    8.59 (8.60).
  - **`just mirror`** now gives the bluffs by opener: El Calculador, last
    after pasos, bets in 52.2 % of its turns and bets without the best hand
    in 8.4 % (48.5 % and 5.8 % before); first to speak 51.0 % and 10.6 %,
    as before.
  - **`matchChance` unchanged**: its constants sit inside a refit's
    intervals, to 40 and to 30. The strict drift check fails at deciles 0
    and 9 by 0.001–0.003 beyond the tolerance, as before.
  - **Pins** re-recorded: 10 of 12 pinned decisions and both pinned
    measurements move.

- **2026-12-09 · #139 measured and closed without a change.** Bots that
  read how many cards each player asked for: the best variant, a
  likelihood table by tenth of the grande, wins 50.4 % against
  `ref@master`, but El Prudente 49.9 %, below the issue's rule, and the
  juego estimate gets worse. The bots give mus in one hand in ten, so the
  discards seldom say anything; the finding goes to #159. The draft spec
  is on `feat/139-cards-asked-for`; the numbers, in the closing comment.

- **2026-12-09 · The deals read the pasos and envites said before (#138).**
  `Knowledge` only read the declarations, the cut and the señas: a rival
  who passed at the grande or envidó at the chica changed nothing in the
  hands a bot estimated with. Now every other seat is dealt, mostly, a hand
  that justifies its pasos and envites of the lances played and its pasos
  said earlier in the lance being played: a paso a hand below the 80th
  percentile of the lance (one above it kept 10 % of the time), an envite
  one at the 70th or above (one below kept 20 %, a bluff). The envites of
  the lance being answered stay with `betSignal`, now 0.24 instead of 0.18:
  the bots that know more open more, and answering more carefully keeps
  matches as long. **The thresholds come from the bots' own play, not from
  people**: in mirror matches a paso almost never comes with a hand in the
  top fifth of its lance, and four envites in five from the top three
  tenths. The owner chose this (variant C) over reading earlier lances
  only. Spec: `docs/specs/2026-12-08-earlier-lances.md`.
  - **Estimates**: the squared error of `winChance` against who won the
    lance, over every decision of 20,000 mirror matches, drops in every
    lance: grande 0.151 → 0.142, chica 0.162 → 0.146, pares 0.144 → 0.114,
    juego 0.156 → 0.135, punto 0.169 → 0.152.
  - **Measured** against the bot before (`ref@master`), 20,000 matches
    each, same deals: 52.4 % (52.0–52.8) to 40 and 52.0 % (51.6–52.4) to
    30, the biggest gain of M6; each personality against its own: El
    Prudente 52.1 % (51.7–52.5), La Temeraria 52.3 % (51.9–52.8), El
    Farolero 51.6 % (51.1–52.0). Against `HeuristicBot` 65.2 %
    (64.5–65.8), the bot before 65.0 % (64.4–65.6).
  - **Matches** (mirror): 8.74 hands against 8.70 to 40, 6.45 against 6.44
    to 30; El Prudente 8.73 (8.73), La Temeraria 8.69 (8.59), El Farolero
    8.60 (8.48). 7.90 tantos a hand against 7.95. Grande and chica go en
    paso half as often; ended by an accepted órdago 47.8 % against 43.9 %.
  - **Cost**: an arena takes 20–45 % longer (more deals rejected).
  - **`matchChance` refitted**: 40, a 0.721, m 0.095 (0.051–0.138); 30, a
    0.704, m 0.080 (0.035–0.125); a second refit lands inside both
    intervals. The strict drift check fails at deciles 0 and 9 by about
    0.001 beyond the tolerance, to 40 and to 30, before and after the
    refit: the tails the logistic form doesn't fit, as after #157.
  - **Pins** re-recorded: every pinned decision and both pinned
    measurements move. #133's test of a desperate órdago uses R-S-6-4:
    after three pasos, R-C-7-4 now reads strong enough at level scores.

- **2026-12-08 · #137 measured and closed without a change.** The constant
  tantos of pares and juego in the break-even (2 and 4, 0 at the punto)
  are always too low, but every bot envite is 2, so the floor of #93 and
  the partner's margin decide, never the break-even: three fixes played
  exactly the same matches as `master`. The right break-even goes to
  #141, where bigger envites make it decide. The draft spec is on
  `feat/137-break-even-tantos`; the numbers, in the closing comment.

- **2026-12-08 · #136 measured and closed without a change.** The bots cut
  the mus at the same rate whatever the score, but the pair behind cutting
  sooner loses (49.8 % against `ref@master`, the issue's rule): every mus
  is a fresh deal, a chance for whoever needs luck. The leader cutting
  sooner wins 0.3–0.4 points but gives mus 20 % less often, against what
  #159 is after; the finding goes there. The draft spec is on
  `feat/136-trailing-pair-cuts`; the numbers, in the closing comment.

- **2026-12-07 · Where the tantos come from, and answering envites more
  carefully (#157).** The owner finds matches of ~8 hands far too short.
  Measured first: the engine counts right (6.17 tantos a hand with no mus
  and every lance en paso, as an independent count of `docs/RULES.md`
  gives), and the rules alone cap a match to 40 at 11.7 hands (8.7 to 30)
  with nobody betting or giving mus. The bots add about 2.1 tantos a hand,
  mostly accepted envites; órdagos don't shorten matches (bots that never
  throw one play the same 8.35 hands). Against Ludoteka's rated games the
  tantos split by lance the same way, but people decide 86 % of juegos by
  an órdago and give mus 0.34 times a hand. Now `StrategicBot.betSignal`,
  what a rival's envite tells about its hand, is 0.18 instead of 0.12: the
  bots accept fewer envites. The owner chose 0.18 over 0.20 (8.78 hands,
  a little weaker against `HeuristicBot`), kept the breakdown in `just
  mirror`, and opened #158 (órdagos at juego, which the thrower wins 97 %
  of the time when accepted) and #159 (mus a third as often as people).
  Spec: `docs/specs/2026-12-05-match-length.md`.
  - **Measured** against the bot before (`ref@master`), 20,000 matches
    each, same deals: 50.7 % (50.4–51.1) to 40 and 50.4 % (50.1–50.7) to
    30; against `HeuristicBot` 65.0 % (64.4–65.6), the bot before 65.4 %
    (64.8–66.0).
  - **Matches** (mirror): 8.70 hands against 8.35 to 40 (half of them 9
    or more, against 8), 6.44 against 6.20 to 30; 7.95 tantos a hand
    against 8.27. Ended by an accepted órdago 43.9 % against 42.7 %.
  - **`just mirror`** now says where the tantos come from: hands per match
    by quantile, tantos per hand by lance and source (en paso, querido,
    «no quiero», pares, juego and punto), envites and raises per lance, mus
    per hand, and who won the órdagos that ended matches.
  - **`matchChance` refitted**: 40, a 0.721 (0.715–0.728), m 0.113
    (0.070–0.157); 30, a 0.705 (0.697–0.713), m 0.099 (0.054–0.144); a
    second refit lands inside both intervals. The strict drift check passes
    at 40; at 30 it fails at deciles 0 and 9 by 0.001 beyond the tolerance
    (0.075 predicted against 0.058, 0.925 against 0.942): the logistic
    form doesn't fit the tails to 30, as after #132. The default run passes.
  - **Pins** re-recorded: every pinned decision and both pinned
    measurements move.

- **2026-12-05 · #134 measured and closed without a change.** Bots that
  know the tantos already secured and the order of the count: re-measured
  after #131–#135 and #151, the situation is real but cheap. 4.0 % of
  matches end in a count the loser would also have gone out in, the pair
  already going out loses 0.8 % of matches by it, and a bot can seldom
  tell (sure of going out in 45 % of the decisions where it is). The
  issue's rule wins 49.9 % against `ref@master`; the best variant 50.3 %.
  The numbers are in the closing comment of #134; the draft spec stays on
  `feat/134-secured-tantos`.

- **2026-12-05 · A credible órdago says what the thrower holds (#135).**
  The issue said the bots refuse almost every órdago at level scores.
  Measured on `master`, they were exploitable the other way round: they
  accepted órdagos thrown with a strong hand on a read that ignored the
  órdago, so a bot that órdagos with a lance read ≥ 0.72 at any score won
  62.9 % (62.3–63.5) against them; bluffed órdagos already lost (29.5 %).
  Now, answering an órdago from a pair not in desperation
  (`StrategicBot.inDesperation`, #133's condition from the thrower's
  side), the read drops by `ordagoSignal` 0.3; a desperate pair's órdago
  is answered as before. The owner chose 0.3 (0.4 leaves a bluff near
  the end winning 50.5 %), kept #133's margin at 0.2, and accepted fewer
  matches ending in an órdago. Spec:
  `docs/specs/2026-12-04-credible-ordago.md`.
  - **Measured** against the bot before (`ref@master`), 20,000 matches
    each, same deals, with the refitted constants: 51.8 % (51.6–52.0) to
    40 and 52.4 % (52.1–52.6) to 30; against `HeuristicBot` 65.4 %
    (64.8–66.0), the bot before 65.6 % (65.0–66.2).
  - **Exploits** against the new bot (prototypes, not committed), 20,000
    matches each: órdago with a lance read ≥ 0.6 40.4 % (39.8–40.9),
    ≥ 0.72 43.2 % (42.7–43.8), ≥ 0.8 45.0 % (44.5–45.6), ≥ 0.9 49.4 %
    (48.9–49.8); at every opening 16.0 %; with the lead within ±4 34.3 %,
    and only near the end 48.5 % (48.2–48.9). #133's rule with a lower
    margin still wins a little (0.0: 50.5 %, −0.1: 50.8 %): the margin
    the owner kept.
  - **Matches** (mirror, to 40): 8.35 hands against 8.18; ended by the
    count 57.3 % against 41.8 %, by an accepted órdago 42.7 % against
    58.2 %. The pair behind stops calling the leader's órdagos with hands
    that lose them: acceptance with the lead −14…−5 20.0 % against
    49.1 %, ≤ −15 28.5 % against 69.4 %, −4…4 9.5 % against 21.4 %.
  - **`matchChance` refitted**: 40, a 0.704 (0.698–0.710), m 0.100
    (0.055–0.144); 30, a 0.697 (0.690–0.705), m 0.105 (0.059–0.150). With
    the old constants the strict drift check failed at 40 (deciles 1, 2,
    7 and 8); with the new ones it passes at every decile, to 40 and to
    30, and a second refit lands inside both intervals.
  - **Pins** re-recorded: 9 of 12 pinned decisions and both pinned
    measurements move.

- **2026-12-04 · The trailing pair órdagos in desperation (#133).** With
  the rivals within 10 of the target and its chance of the juego below
  0.3, a pair opens with an órdago on a lance read of
  `matchChance` + 0.2 − 0.15·boldness (`trailingOrdagoBar`): small
  envites would only feed the rivals. Nobody órdagos in desperation with
  both pairs further from the target: the last of the linear
  `_continuing` line is gone. The owner chose the margin (0.2, not 0.1,
  which wins 0.6 points more but órdagos whatever the cards), more matches
  ending in an órdago as long as they don't get shorter, the refit in this
  issue, and no early desperation. Spec:
  `docs/specs/2026-12-04-trailing-pair-ordago.md`.
  - **Measured** against the bot before (`ref@master`), 20,000 matches
    each, same deals: 50.9 % (50.7–51.1) to 40 and 50.9 % (50.6–51.1) to
    30; against `HeuristicBot` 65.6 % (65.0–66.2), the bot before 64.7 %
    (64.1–65.3).
  - **Matches** (mirror, to 40): 8.18 hands against 8.11; ended by an
    accepted órdago 58.2 % against 45.1 %, by the count 41.8 % against
    54.9 %. The leader refuses almost every desperate órdago, and each
    refusal pays the pair behind a tanto: it climbs back instead of
    feeding the leader.
  - **Openings** with some pair within 10 of the target, envite / órdago:
    5–14 behind 2.6 % / 62.3 % (21.0 % / 16.6 % before); 15 or more
    behind 1.1 % / 80.0 % (2.1 % / 36.0 %). The mirror report now shows
    them by lead band, with the band of whoever threw the órdago that
    ended each match.
  - **`matchChance` refitted**: comebacks are more likely, so a lead is
    worth less. 40: a 0.748 (0.742–0.755), m 0.144 (0.098–0.191); 30: a
    0.740 (0.731–0.748), m 0.169 (0.122–0.217); a second refit with these
    in the bot lands inside both intervals. **The strict drift check
    passes at every decile, to 40 and to 30**: the tails that failed since
    #132 fit now.
  - **Discarded**: the issue's rule as written (W < 0.3 at any score)
    wins 51.6 % but shortens matches to 7.52 hands with 65 % ending in an
    órdago; margins 0.3 and 0.4 win less (50.8 %, 50.4 %).
  - **Pins** re-recorded: every pinned decision and both pinned
    measurements move.

- **2026-12-02 · Two bots are compared on the same luck (#151).** Every
  seat of an arena or mirror match draws from its own random stream,
  `Random(matchSeed * 4 + seat)`, the same in both matches of a deal, and
  the arena's interval comes from the duplicate pairs. Spec:
  `docs/specs/2026-12-02-arena-stream-per-seat.md`; measurements:
  `docs/bot-evaluation.md`, the last section.
  - **Before**, the four bots of a match shared one stream: one more number
    drawn by one bot changed every later decision, so even identical bots
    won both matches of a quarter of the deals by luck. **Now** identical
    bots split every pair and «strategic vs `ref@master`» gives 50.0 % with
    an interval of zero width.
  - **A real difference**, today's bot against the one before #131 and
    #132 (`ref@c8d7053`), half-width of the 95 % interval:

    | Matches | Before (Wilson, as printed) | Before (pairs) | Now (pairs) |
    |---|---|---|---|
    | 2,000 | ±2.19 | ±1.59 | ±0.63 |
    | 5,000 | ±1.39 | ±0.99 | ±0.39 |
    | 20,000 | ±0.69 | ±0.50 | ±0.20 |

    96 % of pairs split, against 74 % before: «new vs previous» needs 1/6
    of the matches of the pairs' interval with shared streams, 1/12 of what
    the Wilson interval claimed. Today's bot wins 50.7 % (50.5–50.9)
    against it; before #151 the same run read 50.5 % (50.0–51.0).
  - **`just bot-issue` keeps 20,000 matches per run.** The gain goes into
    precision, not time: M6 changes have moved «new vs previous» by
    0.0–0.3 points, which 20,000 matches now resolve (±0.20) and 5,000
    don't (±0.39), and the two «new vs ref» arenas cost about a minute
    each. The other runs pair nothing (against `HeuristicBot`, órdagos by
    lead band in the mirror, the refit, the drift check) and need their
    20,000 anyway. The whole set takes 4 min 33 s with the previous bot's
    runs cached, about 10 min with none.
  - **Not touched**: the refit and the drift check keep one stream per
    match (they fit one bot and pair nothing), so the constants of
    `matchChance` and the drift test's outcomes stay as they were; the
    app's table already gave each bot its own stream; no bot decides
    differently (`test/bots/decisions_pin_test.dart` unchanged).
  - **Baselines with the new streams** (20,000 matches, seeds from 0, to
    40): `StrategicBot` beats `HeuristicBot` 64.7 % (64.1–65.3) and random
    79.1 % (78.5–79.6). Mirror matches of El Calculador: 8.11 hands per
    match, ended by the count 54.9 %, by an accepted órdago 45.1 %, never by
    a «no quiero». **Arena and mirror numbers recorded before #151 aren't
    comparable** with these: the same seeds play other matches.

- **2026-12-02 · The bots are measured on every core, the same numbers for
  the same seeds (#147).** Investigation: `docs/bot-evaluation.md`; spec:
  `docs/specs/2026-12-01-fast-bot-evaluation.md`. The owner chose: the
  cheaper estimator in this issue, one random stream per seat in the arena
  as its own issue next, 20,000-match runs local only, runs back to back.
  - **Cheaper estimator, same decisions**: `Knowledge` deals card indices
    and values hands from tables built from `HandValue`, drawing the same
    random numbers in the same order. 6–8× faster per core. Old and new
    played the same 20,000 matches per personality (to 40, 8 reyes, señas;
    4.3–4.8 million logged events each) identically, hand by hand;
    `test/bots/decisions_pin_test.dart` pins the moves of 36 matches over
    every personality and rule set, recorded from `master` before the change.
  - **Every core**: `lib/bots/evaluation.dart` runs seed ranges on isolates
    and merges them in order, so a result doesn't depend on the workers
    (`test/bots/evaluation_test.dart`, `results_pin_test.dart`).
  - **One runner**: `tool/eval.dart` (`just arena`, `mirror`, `refit`,
    `drift`, `bot-issue`): every core, keeps the Mac awake, progress with
    time left and a warning when the fanless M4 throttles, one run at a time
    across worktrees, Markdown for the PR, a cache of every chunk in
    `.git/eval/` keyed by the code of each bot and of what measures it, and
    the previous `StrategicBot` from a git ref (`ref@master`). The strict
    tests and the simulation use every core too.
  - **Measured on the M4, before → after**, 20,000 matches each:

    | Run | Before | After |
    |---|---|---|
    | Arena, `StrategicBot` vs `HeuristicBot` | 19 min 17 s (`tool/arena.dart`) | 39 s (`just arena`); 64 s through `tool/arena.dart` |
    | Strict drift check, 40 and 30 | 71 min 12 s (`flutter test`) | 1 min 59 s (`just drift`) |
    | Simulation | 1 min 58 s | 37 s (`just simulate`) |
    | Refit to 40 | ~9 min (`tool/match_chance.dart`) | 1 min 23 s |
    | `just bot-issue` (10 runs, 200,000 matches) | ~4 h, one run at a time | 29 min 50 s against `master`'s slow bot; ~10 min once the bot before is fast too, and ~7 min with its runs cached; 3 s all cached |

    Same results: the arena gives 64.9 % (64.3–65.6) before and after, the
    drift check fails at the same deciles (0 and 9, both targets, as in
    `master`), and the new bot against `master`'s wins exactly 50.0 % on
    the same deals.
  - **Follow-ups** (they change numbers or decisions): one random stream per
    seat in the arena and an interval from the duplicate pairs (both done
    in #151), a partial shuffle and direct dealing
    of hands that agree (~2.5–3× more), stopping a read once it is clear.
    `HeuristicBot` with boldness above 0.5 (La Temeraria, El Farolero)
    raised forever against itself; since #156 a team says at most two
    envites in a lance, as #75 gave `StrategicBot`, and its mirrors end
    (El Calculador never raises: its decisions and the pins don't move).

- **2026-12-01 · An órdago is answered on the chance of winning the match
  (#131).** Answering an órdago, a bot compared its read of the lance with
  `_continuing`, a line in the lead blind to what is left and to the mano.
  Now it compares it with `StrategicBot.nextHandChance(view, give:)`:
  `matchChance` (#130) of the score after refusing, with the next hand's
  mano, which is the other pair's. A refusal that hands the rivals the
  match is never said, as #129 does for envites. The partner margin (0.1)
  stays; boldness doesn't enter, as before. `_continuing`, unused once #132
  stopped `_open` from using it, is gone. Spec:
  `docs/specs/2026-12-01-accept-ordago-on-match-chance.md`.
  - **Measured** against the bot in `master` with #132 (20,000 duplicate
    matches to 40 on the same deals): 50.1 % (49.4–50.8). A style change
    that doesn't lose, as the owner accepted. Before #132, 50.0 %
    (49.3–50.7) at 40 and 50.1 % (49.4–50.8) at 30.
  - **Acceptance of órdagos** in mirror matches to 40 (20,000 each, same
    seeds), with some pair at 30 or more, by lead:

    | Lead | Before | Now |
    |---|---|---|
    | ≤ −15 | 70.9 % (68.5–73.2) | 72.8 % (70.0–75.5) |
    | −14…−5 | 38.0 % (37.0–39.0) | 56.5 % (55.4–57.6) |
    | −4…4 | 17.6 % (16.9–18.3) | 22.8 % (22.0–23.5) |
    | 5…14 | 7.0 % (6.5–7.4) | 4.0 % (3.7–4.4) |
    | ≥ 15 | 1.5 % (1.3–1.7) | 1.1 % (1.0–1.2) |
    | both below 30 | 1.9 % (1.7–2.1) | 2.6 % (2.3–2.8) |

    The trailing pair accepts far more near the end and the leader less.
  - **Hands per match** go down a little: 8.12 against 8.14 in mirror
    matches, −0.019 (±0.006) paired by seed (−0.053 before #132). More
    accepted órdagos end more matches.
  - **`matchChance` refitted** with #131 and #132 in, 20,000 matches per
    target (seeds 1–20,000): 40, a 0.840 (0.833–0.847), m 0.129
    (0.080–0.177); 30, a 0.838 (0.829–0.846), m 0.143 (0.093–0.193). `a`
    had moved beyond its interval. On the drift test's seeds the fit lands
    at a 0.858 (40) and 0.861 (30), outside those intervals: deals of one
    match are correlated, so the intervals are optimistic. The strict
    drift test fails at the tails as in `master`: at 40, decile 0 predicts
    0.061 and 0.048 happens (0.064 and 0.049 in `master`) and decile 9
    0.939 against 0.952 (0.936 and 0.951); at 30, decile 0 0.066 against
    0.050 (0.067 and 0.053) and decile 9 0.934 against 0.950 (0.933 and
    0.947). Deciles 1–8 fit within 0.008.

- **2026-12-01 · The leader keeps off the órdago (#132).** The pair close
  to winning no longer stakes the match on one lance it is not surer of
  than of the juego. Spec:
  `docs/specs/2026-12-01-leader-keeps-off-the-ordago.md`.
  - **The rule**: opening a lance, a pair whose `matchChance` (with the
    next hand's mano) is at least 0.7 throws an órdago only with its own
    score at the target − 10 or more and a lance read of max(0.95 −
    0.15·b, W + 0.05 − 0.1·(b − 0.5)). Above W ≈ 0.95 only La Temeraria
    can. Everyone else opens with an órdago as before; the pair behind is
    #133.
  - **Measured** over 20,000 mirror matches of El Calculador, same seeds:
    with ≤ 5 tantos left and the rivals ≥ 15 away, a pair throws 0.103
    (0.100–0.107) órdagos per hand, against 0.428 (0.413–0.444) before.
    Matches last 8.11 hands (8.09–8.13) against 8.00 (7.98–8.02), and
    end in an accepted órdago 42.3 % of the time (41.6–42.9) against
    58.5 % (57.8–59.2). By who threw it: the leader 23.4 % of matches
    (39.9 % before), level pairs 10.3 % (10.8 %), the pair behind 8.5 %
    (7.8 %).
  - **Strength**, 20,000 duplicate matches on the same deals: 50.3 %
    (49.6–50.9) against the bot before; against `HeuristicBot` 64.8 %
    (64.2–65.5), against 63.8 % (63.2–64.5) for the bot before.
  - **`matchChance` refitted**: longer matches moved its curve. On
    20,000 matches per target: 40, a 0.783 (0.776–0.790), m 0.153
    (0.105–0.201); 30, a 0.809 (0.801–0.818), m 0.160 (0.111–0.209).
    **Open**: the strict drift test still fails at decile 0 (at 40 it
    predicts 0.064 and 0.049 happens, at 30 0.067 and 0.053; tolerance
    about 0.01); the other deciles fit. A pair far behind wins less than
    the curve's shape allows now that leaders seldom give a match away;
    fitting that tail needs another form, left for an issue of its own.
    The default run (200 matches) passes.

- **2026-11-30 · A «no quiero» that gives the match is never said (#129).**
  The first issue of «M6 · Bots: el final de la partida». A «no quiero» is
  scored at once and ends the match if it takes the rivals to the target
  (R-FIN-2); the bots answered on a break-even in tantos and lost matches
  for one tanto. Spec: `docs/specs/2026-11-30-no-quiero-that-ends-match.md`.
  - **Answering an envite** (not an órdago) whose «no quiero» takes the
    rivals to the target, a bot never refuses: where it would, it says
    quiero, also when its partner could still answer. Raises and órdagos it
    would say anyway stay.
  - **Opening a lance** one tanto short of the target, it envida 2 with any
    hand: the rivals' «no quiero» takes it out. An órdago it would throw
    still goes first.
  - **Measured** over 20,000 duplicate matches on the same deals: 50.3 %
    (49.6–51.0) against the bot before; the answering rule alone, 50.0 %
    (49.3–50.6), so the opening rule doesn't cost. Between today's bots
    1,197 of 20,000 matches ended by refusing an envite; now none (the 522
    refused órdagos are #131's). Hands per match unchanged (8.02).
  - **Against `HeuristicBot`**: 63.8 % (63.2–64.5), against 62.8 %
    (62.2–63.5) before on the same deals. The 65 % recorded before came
    from runs of 500 matches; over 20,000 the bot before reaches 62.8 %.
    From now on the criterion is not doing worse than the previous bot
    on the same deals.
  - **The arena** reports hands per match (the milestone's metric) and the
    matches each team lost by its own «no quiero».

- **2026-11-30 · The chance of winning a juego from the score (#130).**
  The base of M6: `matchChance(us, them, target, mano:)`
  (`lib/bots/match_chance.dart`) gives the chance that a pair wins the
  juego from the score at a deal, σ((a·(needThem − needUs) ± m) /
  √(needUs + needThem)), + m when that pair is mano in the hand dealt. 1
  once a pair reached the target, 0 once the rivals did. It changes no
  decision yet: #131 replaces `_continuing` with it.
  - **Fitted** by `tool/match_chance.dart` on 20,000 matches of El
    Calculador in all four seats, per target, since matches to 30 are
    shorter (5.9 hands against 8.0) and the curve differs:

    | Target | a | m |
    |---|---|---|
    | 40 | 0.755 (0.749–0.762) | 0.116 (0.068–0.164) |
    | 30 | 0.784 (0.775–0.792) | 0.138 (0.089–0.188) |

    Calibrated by decile within 0.005 at 40 and 0.007 at 30. The research
    had fitted a = 0.781 at 40 on other seeds; on these it misses two
    deciles by 0.012. The mano is the one dealt to: in the first hand's mus
    corrido whoever cuts becomes mano, and counting that one inflates m.
  - **When the bots' style changes**, refit:
    `dart run tool/match_chance.dart 40 20000` and `30 20000`. A test
    plays seeded matches to each target and fails when a decile drifts
    beyond 3·√(2p(1−p)/n); `MATCH_CHANCE_MATCHES=20000` makes it strict.
  - **Refitted with #132** (40: a 0.783, m 0.153; 30: a 0.809, m 0.160).
- **2026-11-24 · Uploads to TestFlight (#42).** `tool/ci.sh build-ipa`
  builds the `.ipa` with the release flags and automatic, cloud-managed
  signing (`xcodebuild -allowProvisioningUpdates`, no certificate kept
  anywhere); `tool/ci.sh upload-testflight` uploads it with `xcrun altool`,
  which comes with Xcode and only uploads builds. The workflow **TestFlight**
  (`testflight.yml`) runs both on macOS with a team App Store Connect API
  key (secrets `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`) and keeps the
  debug symbols. It runs by hand until a first upload works, then joins
  **Release**. Build numbers are the `+N` of `pubspec.yaml`, as on Android.
  The key must be Admin: with App Manager the export is refused access to
  cloud-managed distribution certificates; with Admin it signs (tried on
  2026-11-24). Also: tags upload to Play
  as drafts until the app is published, and both stores declare simulated
  gambling (bets for points): 18+ on the App Store and in Europe on Play,
  Teen in the US, not offered in South Korea.

- **2026-10-14 · Uploads to Google Play from CI (#42).** The workflow
  **Google Play** (`play.yml`) builds the bundle signed with the upload key
  (rebuilt from secrets), keeps the debug symbols as an artifact and uploads
  the bundle and the store listing in `fastlane/` with fastlane, as the
  service account `play-publisher` of the Google Cloud project
  `larridev-play`. The Release workflow runs it for every tag, to the
  internal testing track; it can also be run by hand. The upload key
  (`~/keys/masmus-upload-keystore.jks`) is backed up by the owner; Play App
  Signing keeps the app signing key.
- **2026-10-14 · A smaller app (#120).** The `.aab` uploaded to Play is
  ~50 MB because it carries every CPU architecture; an arm64 phone
  downloads ~9 MB, of which ~5.2 MB is the Flutter engine. Measured on the
  arm64 split APK (gzip of its contents), the download goes from 8.9 to
  8.1 MB:
  - **Fonts**: subset to Latin, general punctuation and every character the
    texts use (`tool/subset_fonts.sh`, from the full fonts kept in
    `assets/fonts/source/`, which aren't bundled; it fails if the subset
    drops a character the app uses): 0.64 → 0.19 MB.
  - **Dart code**: release builds are obfuscated and keep their debug
    symbols apart (`--obfuscate --split-debug-info`, in `tool/ci.sh`):
    1.98 → 1.59 MB.
  - **`cupertino_icons`**, bundled but never used, is gone.
  Goldens are unchanged.
- **2026-10-12 · Store listings, the site and the accounts (#44, part 1).**
  - **Accounts**: the owner's Google Play account (`larridev`, personal)
    holds «Más Mus» (`dev.larri.masmus`, a free game, `es-ES`) and «1RM»
    (free, `en-US` with `es-ES`); both package names are registered for
    Android developer verification. A personal account needs a closed test
    with 12 testers for 14 days per app before production. The Apple
    Developer Program enrolment is pending on the owner's side.
  - **Site**: `masmus.larri.dev`, with `/privacy/` and `/terms/`, in its own
    repo (`clarriu97/masmus-landing`), deployed by Cloudflare Workers on
    every push, as 1RM's. `info.masmus@larri.dev` forwards to the owner.
  - **Listings** in `fastlane/` (the layout `deliver` and `supply` read, for
    a later upload from CI): the texts, checked against each store's limits
    by `test/platform/store_listing_test.dart`, and six screenshots per
    store, the Play feature graphic and its icon. The images are drawn by
    golden tests from the app's real screens (`test/goldens/store_test.dart`)
    and copied as JPEG by `tool/store_images.sh`, since both stores refuse
    alpha.
- **2026-10-04 · E2E in CI, the local gate and releases (#41), as in 1RM.**
  How each gate works: `docs/RELEASING.md`.
  - **E2E workflow**: after every merge, nightly, on demand and for every
    tag, the e2e flows run on the small and the large iPhone and on
    Android API 24 (small) and 35 (large), plus a smoke test of the release
    build on API 35. Not on pull requests: device runs on shared machines
    sometimes fail to attach.
  - **Release smoke test** (`tool/ci.sh smoke-android-release`): the R8
    build installed fresh starts a match, makes a move, is killed and
    offers «Continuar».
  - **`local-e2e`**: `tool/ci.sh all` now runs both iPhone sizes and, when
    everything passes on a pushed commit with no local changes, reports
    the `local-e2e` status, which `master` requires.
  - **Release workflow**: on `v*` tags; the tag must match `pubspec.yaml`,
    and the checks, builds and e2e must pass.
- **2026-10-04 · Acerca de (#40, done).** At the end of Ajustes (a third
  button on the start screen didn't fit at large text): the version, that
  nothing leaves the phone, and the web, privacy, terms and contact on
  `masmus.larri.dev`, opened outside the app (`Links`, over
  `url_launcher`), plus the licenses. A link nothing can open says so.
  The version shown (`appVersion`, `appBuild`) is checked against
  `pubspec.yaml` by `test/platform/release_config_test.dart`, which also
  checks the release configuration of both platforms. **Before release**:
  the site and its `/privacy/` and `/terms/` pages, and the mailbox, must
  exist (#44).
- **2026-10-04 · Gradle 9.3.1, AGP 9.1.0, Kotlin 2.4.0 (#40).** Flutter
  warned it would soon drop Gradle 8.14, AGP 8.11 and Kotlin 2.2. The
  Android build follows the template of Flutter 3.47: no `kotlin-android`
  plugin in the app, `kotlin { compilerOptions }` instead of
  `kotlinOptions`.
- **2026-10-04 · Release configuration, part 1 (#40).** The owner chose:
  iPhone only on iOS, as 1RM, and `masmus.larri.dev` (with `/privacy/` and
  `/terms/`) and `info.masmus@larri.dev` for the web, privacy and contact
  that «Acerca de» and the stores link to; the site comes with #44.
  - **iOS**: iPhone only (`TARGETED_DEVICE_FAMILY = 1`), portrait only,
    `ITSAppUsesNonExemptEncryption = false`, and a privacy manifest
    (`PrivacyInfo.xcprivacy`): no tracking, no data collected, no
    required-reason APIs of its own.
  - **Android**: release builds are shrunk with R8 and signed from
    `android/key.properties` (out of git) or, without it, with the debug
    key so they still build locally and in CI. The minified release
    opens on the emulator.
- **2026-10-04 · The table sounds (#39, part 2).** The owner chose
  Kenney's Casino Audio (CC0) over no sound in v1.
  - **Four sounds**, each one short, from `assets/sounds/` (AAC, 68 KB in
    all): a shuffle when a hand is dealt, a card for the deal after the
    discards, chips for each envite and a handful of chips for an órdago,
    as the table shows them. Nothing else sounds.
  - **They never get in the way**: on iOS the audio session is «ambient»
    (silent with the phone's switch, mixed with the player's music); on
    Android they take no audio focus, so music goes on.
  - **«Sonido»** in Ajustes, on by default; settings saved before it read
    it as on.
  - **`audioplayers`**: the SDK plays no audio files. `Sounds` is a service
    with a `RecordedSounds` fake for tests; the table plays them, as it
    vibrates. Its position updates are off: nothing needs them, and they
    kept a frame callback alive.
- **2026-10-04 · Vibration can be turned off (#39, part 1).** «Vibración»
  in Ajustes, on by default: the phone taps once when your turn comes,
  and nothing else vibrates. Settings saved before it existed read it as
  on, so the format keeps `schemaVersion` 1. Motion was already done:
  every animation takes its duration and curve from `AppMotion` and has a
  static fallback with reduced motion. Sound waits for the owner: it needs
  licensed recordings and an audio plugin.
- **2026-10-04 · The table, told to screen readers (#38).** An audit of
  what VoiceOver and TalkBack get from every screen found:
  - **The live summary of the table never reached them**: it had no size,
    so Flutter dropped it, and VoiceOver ignores live regions anyway. Now
    the table narrates each thing as it is shown, in the words of «Lo que
    va de mano» («La Temeraria: Envido 5», «Grande», «→ Nosotros +1»),
    then whose turn it is and what your partner advises: announcements on
    iOS, a live region on Android, which has dropped announcements.
  - **What they didn't hear**: that you are mano (now «Eres mano») and your
    partner's advice (now on its seat too).
  - **Headings**: the titles and sections of every screen, the count, the
    end and the history are headings, so a screen reader can jump between
    them.
  - **Capitals**: the score and section labels, drawn in capitals, are read
    in their own case.
  Cards, señas, cuts, bets and buttons were already heard well; tap
  targets, contrast and text at 200 % were already in the layout matrix.
  Before each release, a pass by hand with VoiceOver and TalkBack (#40).
- **2026-10-04 · #103 closed.** The owner accepted the finding below: what
  the partner holds barely moves a match to 40, so reading señas can't win
  measurably more.
- **2026-10-04 · Reading señas no longer costs matches (#103, part 1).**
  Measured over 20,000 matches on the same deals, bots that read their
  partner's señas won 48.3 % (47.6–49.0) against bots that don't: knowing
  more made them play worse.
  - **The mus**: with a partner who told duples, medias or 31, a reader cut
    with nothing in its own hand, every time. Its partner's good cards stay
    through the mus, so cutting depends on what its own cards are worth:
    the señas are no longer read there, as in the discards. Even seeing the
    partner's very cards, reading them at the mus wins 46.7 %.
  - **The partner's envite** no longer raises the read when its señas
    already told what it holds: it was counted twice.
  - **Now** readers win 49.5 % (48.8–50.2): even, no longer worse. Against
    `HeuristicBot`, 65.0 % (62.0–67.9); against random, 80.5 %.
  - **The ceiling**: a bot that sees its partner's cards, not just its
    señas, wins about 50 % with the bot's current decisions; one that sees
    all four hands, 67 %. So what the partner holds hardly moves who wins
    a match to 40, and the señas can't do better than that. The rivals'
    hands are what count.
  - **Calibration**: answering an envite, the bots think they win far more
    often than they do (a read of 0.45 wins about 11 % of the time).
    Treating each envite as evidence that its team wins the lance fixes the
    calibration, but loses strength against `HeuristicBot` (60–64 %), whose
    bets are looser. Not done.
- **2026-10-01 · Four personalities you can tell apart (#37).** They stay
  numbers of the same bot (boldness and bluffing), never logic on a name.
  - **La Temeraria** bluffs less (0.4) and is told apart by what she
    says she is: she accepts almost everything and loves the órdago.
  - **Boldness** now also moves when a bot cuts the mus (±1.5 points of
    advantage per unit from the middle), the lowest read it accepts with
    (±0.3), the break-even it answers at and the órdago near the end.
  - **The arena** reports how often each team accepts.
  - **Measured** against El Calculador, 300 matches each:

    | | Envites | Bluffs | Accepts | Cuts | Órdagos |
    |---|---|---|---|---|---|
    | Prudente | 1.12 | 13.8 % | 15 % | 0.47 | 0.12 |
    | Calculador | 1.19 | 16.4 % | 18 % | 0.50 | 0.15 |
    | Farolero | 1.36 | 23.3 % | 20 % | 0.52 | 0.17 |
    | Temeraria | 1.26 | 18.6 % | 23 % | 0.54 | 0.18 |

    They win 47–51 % against El Calculador and 77–81 % against random. A
    test checks these orders and that each beats random.
  - **New match**: «Rivales», at random by default or any pair of the
    other bots, each tile with their faces; partners show their face too.
- **2026-10-01 · A partner who plays with you (#36).**
  - **It leaves you the decision**: answering an envite with you still to
    answer after it, a bot accepts only when it is clear (a read of 0.6,
    a little less the bolder it is) and otherwise says «no quiero» and
    leaves it to you. Against an órdago it wants a read 0.1 above what
    refusing leaves.
  - **Your envite counts**: a partner's envite in the lance raises the
    read by 0.1. The extra discount for being raised over an envite now
    applies only to the bot that bet itself.
  - **«Consultar al compañero»**: an icon in the top bar on your turn
    (not while discarding, where it can't judge cards it doesn't see).
    Your partner answers by its seat what it would do in your place
    («Yo: Quiero»), from its own cards, what was said and your señas,
    until you play. It is never played or logged. On narrow phones
    «Salir» becomes an icon to make room.
  - **Measured**: arena 66.2 % (61.9–70.2) against `HeuristicBot`.
- **2026-10-01 · The bots have faces, and the partner's make the señas
  (#104).** Asked by the owner.
  - **The faces** (`FacePainter`, `lib/ui/faces/`) are drawn in code in
    the flat inks of the deck: El Prudente with a boina and a grey
    moustache, La Temeraria with a dark bob and gold earrings, El
    Calculador with round glasses and a tie, El Farolero with sideburns
    and a cheeky grin.
  - **Alive** (`BotFace`): they blink and glance around at their own
    pace, look up while they think and move their mouths when they
    speak. It runs on timers, not a running animation, so it never keeps
    a test from settling.
  - **Señas**: your partner makes each new seña with the gesture of
    R-SEN-1, 1.5 s each, one after another; its name stays under the
    seat for whoever doesn't know them yet.
  - **«Cómo se juega»**: the cheat sheet shows each gesture on a face.
  - **Reduced motion**: still faces, and the señas are read in words.
- **2026-09-29 · Señas at the table (#35, part 2).**
  - **Your partner's** show on its seat, in bold under its role («Seña:
    Ciego»), as they are made.
  - **Yours** show by your cards («Tu seña: Duples»), beside «Te toca», so
    you know what you told. It never shrinks the hand help: on the
    smallest phones that made the help unreadable.
  - **Rivals' señas** are never shown.
  - **«Cómo se juega»** has a section on señas with the cheat sheet: each
    seña and its gesture.
  - **«Señas» (con/sin)** in Nueva partida and in Ajustes.
- **2026-09-29 · Señas, the rules and the bots (#35, part 1).**
  - **Rules**: R-SEN-1 to R-SEN-5 in `docs/RULES.md`, from the published
    rulebooks: dos reyes, medias de reyes, dos ases, medias de ases,
    medias, duples, treinta y una, treinta and ciego. They are true and
    complete, made on seeing the cards and never during mus corrido;
    medias wait for the grande to close and treinta for the punto. A
    match can be played without them (`Rules.senas`, on by default, for
    both pairs).
  - **Engine**: `senasOf(hand, seat)` is a pure function of the cards and
    of how far the hand is. Since señas can't be false or partial,
    nobody chooses them: the partners make them.
  - **Bots**: they deal their partner, when estimating, only hands that
    make the same señas. The estimates get measurably closer to what
    happens: the squared error of the chance of winning drops from 0.22
    to 0.18 at grande and from 0.21 to 0.16 at chica over 600 deals.
    Readers against bots that ignore señas win 49–50 % over 1000–3000
    matches: the decisions don't cash in the better estimates yet.
    Against `HeuristicBot`, 67.0 % (62.8–71.0).
  - **Discards**: they don't read the señas; the partner is about to
    change its cards too.
- **2026-09-29 · A partner's «no quiero» counts (#99).** The owner, mano,
  cut and bet 4 at the punto, and a bot accepted with 17. Reproduced: a
  rival refused and left it to his partner, who then estimated as if the
  hand of the one who had just refused could still win the lance. Now,
  once the partner has refused the bet on the table, a bot estimates
  with its own hand alone (`winChance(partner: false)`). Over 1014 deals
  with nobody at juego, nobody accepts an envite at the punto with 18 or
  less, and 27–29 still accept four times in five. Arena: 65.6 %
  (61.3–69.6) against `HeuristicBot`.
- **2026-09-29 · The bots read the cut (#97).** Asked by the owner. Whoever
  says «no hay mus» is usually pleased with their cards.
  - **Estimates**: `Knowledge` deals whoever cut, mostly, a hand
    `worthCutting`: medias or duples, a pair of kings or of aces, la 31,
    or pares and juego together. A hand that isn't is kept 25 % of the
    time (a cut can be a bluff), or 50 % if the cutter is mano, who cuts
    looser.
  - **So**: a rival's cut lowers a bot's chances in every envite and
    answer, and a partner's cut raises them.
  - **Bluffs** against rivals who cut are cut by (1 − bluffing) × 0.7: El
    Prudente bluffs 37 % as often, El Calculador 51 %, La Temeraria 86 %,
    El Farolero 97 %.
  - **Measured**: head to head against the previous bot, 51.0 %
    (Calculador) and 51.6 % (Farolero) over 800 matches, so it doesn't
    play worse and plays more like people. Still unused: how many cards
    each asked for in the discards.
- **2026-09-29 · Who cut the mus, all hand long (#95).** «No se ve quién
  corta, y es información básica». Whoever cut keeps a pair of scissors
  on a cream disc (`CutBadge`) beside their avatar, opposite the mano's
  token, and «cortó el mus» under their name for the rest of the hand, or
  the scissors by your cards if you cut. Screen readers hear it.
- **2026-09-29 · Nobody pays to see (#93).** The owner saw El Farolero bet
  at grande with nothing and then accept his raise. Answering, a bot now
  discounts its read by 0.1 more when the rivals raised over its own
  envite, and never accepts below a read of 0.3, or 0.4 after such a
  raise, whatever the odds of the pot; below that it refuses or, a
  bluffer, sometimes raises again. The arena holds: 65.2 % (60.9–69.2)
  against `HeuristicBot`. The tests of #75, lost on the way, are back.
- **2026-09-29 · A match of one juego, or the best of three or five
  (#88).** The owner asked for it after his second playtest; vacas left
  the list of things out of v1.
  - **Rule**: R-FIN-5. Each juego starts from zero, with the mano after
    the last one and mus corrido.
  - **Where it is chosen**: «Juegos» (Uno, De 3, De 5) in Nueva partida
    and in Ajustes, one by default.
  - **Engine**: `Rules.games`. `MatchState` is one juego: `isOver` and
    `winner` are the juego's, `games` the juegos won before it,
    `matchWinner` who has won enough, and `nextGame()` deals the next
    one.
  - **At the table**: the juegos under the target («juegos 1–0»).
  - **End of a juego**: whoever won it, how the match stands, and
    «Siguiente juego» until the match is won. Only then «Revancha».
  - **Saving**: a match between juegos is kept, and one saved before
    juegos existed reads as one juego.
- **2026-09-29 · The mano carries a token; the deck sits in the corner
  (#87).** The deck beside a bot didn't say whether that bot or the next
  was mano, and «mano» in small print wasn't enough.
  - **Token**: the mano now carries a token, a cream disc with an «M» in
    the colours of the deck (`ManoToken`), like a dealer's button at
    poker. It sits on the avatar of a bot mano, or by your cards, doesn't
    step back with its seat, and moves with the mano. The word «mano»
    left the seats.
  - **Deck**: it sits on the table itself, in the corner between the
    postre, who deals, and the mano; the deal flies from there.
  - **Mus corrido**: during the mus of the first hand a strip under the
    row of the hand says «Mus corrido: quien corte será mano». The middle
    of the table says who deals while dealing («REPARTE · La
    Temeraria»), and who becomes mano when it moves («MANO · El
    Prudente»), held 1.8 s like a cut.
- **2026-09-29 · Who has the floor, from across the room (#86).** In his
  second playtest the owner still couldn't tell who speaks, who starts
  after the deal or when his turn comes. Now whoever has the floor (whose
  turn it is or, while the table shows what just happened, whoever just
  said it) stands out: every other seat steps back to 40 % (their bubbles
  don't, so what was said stays readable), and a brass arrow in the middle
  of the table points at them. On your turn your cards are framed in brass
  and the phone gives a medium haptic tap, once, when it comes.
- **2026-09-29 · An accepted órdago scores the whole game (#84).** The
  owner lost a match to an órdago and the end said «Nosotros 0 · Ellos 0»:
  the órdago decided the match without scoring anything. Now its lance
  carries the tantos that take the winner to the target (R-FIN-3), so the
  count adds up and the end reads, say, «21 · 40».
- **2026-09-29 · The deck by the mano, and the deal (#79).** As at a real
  table, the deck sits by the mano, on the side of the postre who deals:
  left of your cards when you are mano, and beside the cards of a bot
  mano. Cards are dealt from it, one after another from the mano on: all
  sixteen at the start of every hand (`Deal.hand`) and, after the
  discards, the ones each player asked for. Each card flies 350 ms, 110 ms
  after the one before (about 2 s for a whole hand). The timing lives in
  `MatchController` (`dealing`): nobody moves, and it is nobody's turn,
  until they land. While the discards go on, each player holds only the
  cards it kept. A saved match resumes with its cards already dealt. With
  reduced motion the cards are there at once. The fade of new cards is
  gone: the deal replaces it.
- **2026-09-29 · Who speaks and what happened, at a glance (#78).**
  - The bot whose turn it is is edged in brass, and its bubble is three
    dots lighting up in turn (still with reduced motion); screen readers
    hear «pensando».
  - A word just said pops into its bubble; rebuilding the table doesn't
    pop it again, only a new word.
  - By your cards: «Te toca», in brass, when it is your turn, and
    otherwise what you last said. «Mano» is a plain chip now, so brass
    means only whose turn it is.
  - In the middle of the table, the lance being played and what is bet
    («GRANDE 2», «¿Pares?», «¿Mus?», «descartes»), and while the table
    holds the close of a lance, how it went («en paso», «Nosotros +1»),
    edged in brass.
  - «Lo que va de mano», from the top bar: everything said so far, step by
    step, as a conversation («El Prudente: Envido 2», «→ querido 2»,
    «La Temeraria pasa a ser mano»).
- **2026-09-29 · The table tells the hand one thing at a time (#77).**
  Playing the new table, the owner still couldn't follow who speaks, who
  cut the mus or what happened before his turn, and the bots were too fast
  to follow even paying attention. One move can bring many things (the last
  paso closes the chica, everyone declares pares, pares close sin disputa,
  everyone declares juego…) and the table drew them all at once. Now
  `MatchController` shows the table one event of the log at a time
  (`shown`): the move at once, then each thing it brought after the one
  before has been held long enough to read it: 1 s a word or a
  declaration, 1.8 s a «no hay mus» and the close of a lance or of the
  hand, 0.7 s the start of a lance. While the cut is held, the middle of
  the table says «MUS · cortado»: in mus corrido whoever cuts becomes
  mano and speaks first in the grande, so their bubble soon gives way to
  their dots. Nobody moves and nothing can be tapped meanwhile, and the
  count and the end of the match wait for it. `TableView.of(…, shown:)`
  reads the table at that point of the log: the steps, what each one said,
  what is bet, the score and who is mano. Declarations of pares and juego
  start a step of their own, so they show one by one as a conversation,
  also when everyone or nobody has. The bots think longer: 3.2 s slow,
  2.2 s normal, 1.2 s fast, and the holds scale with the pace (×1.4, ×1,
  ×0.6).
- **2026-09-29 · Envites have an end (#75).** In the owner's first real
  match the bots raised each other to 40 in the first hand: `StrategicBot`
  answered every raise with the same read of its hand, so two strong hands
  raised by 2 forever. Now every envite of the rivals in the lance lowers
  its read by 0.12, and a team says at most two envites in a lance (the
  envite and one raise); after that it accepts, refuses or goes to órdago.
  Simulated matches check it after every move; the arena is unchanged
  (63.4 % against `HeuristicBot`).
- **2026-09-28 · Identity (#21).** The app is called «Más Mus» on the home
  screen of both platforms and in the task switcher. Its icon is two cream
  cards on the felt, an oros in front and a copas behind, drawn with the
  deck's own art by `test/goldens/branding_test.dart`. The PNGs it writes
  in `assets/branding/` are goldens too, so the icon can't change unseen:
  the full icon, the adaptive foreground, the monochrome for Android 13 and
  the two native splashes. `flutter_launcher_icons` and
  `flutter_native_splash` turn them into platform assets. After running
  them, keep `ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS =
  YES` in the Xcode project, which the icon tool breaks, and leave
  `Info.plist` as it was, which the splash tool rewrites. The app opens
  straight on the start screen.
- **2026-09-28 · How to play (#30).** «Cómo se juega», from the start screen
  and from the table's «?», tells the rules of this file for playing, in
  the table's vocabulary: the basics, the cards, mano and postre, mus and
  discards, the four lances with examples the engine agrees with, bets and
  the count. «Reparto limpio» says the deck is shuffled at random, that the
  bots see only their own cards and what is said, and that every card can
  be checked at the end of the hand. It ends with a glossary.
- **2026-09-28 · Settings (part of #30).** «Ajustes», from the start
  screen, keeps:
  - the rules new matches start with (8 or 4 reyes, a 40 or 30);
  - the bots' pace (lento, normal, rápido);
  - whether the table says what your hand is worth.
  Every change is saved at once to `settings.json`, through `JsonFile`, the
  same safe write the match uses: a temporary file renamed over the real
  one, writes queued, unreadable files set aside. A damaged file, or one
  from a newer version, gives the defaults. Sound and vibration come with
  #39.
- **2026-09-28 · Saving and resuming a match (#29).**
  - **What is saved**: after every move the match in progress is saved to
    `match.json` in the app's support directory (`path_provider`), with who
    plays each bot seat (`SavedMatch`) and a `schemaVersion`.
  - **How**: through a temporary file renamed over the real one, one write
    after another; a match that is over is cleared.
  - **Unreadable files**: a damaged file, or one from a newer version, is
    renamed aside, never overwritten, and the start screen says so.
  - **Resuming**: with a match saved, the start shows «Partida en curso»
    (score, rules, hand, partner) and «Continuar» resumes it with the same
    bots in the same seats. Starting another one asks first, and only
    confirming drops the saved one.
  An e2e plays, throws the app away, opens it again from disk and finds the
  same cards in your hand.
- **2026-09-28 · End of match and rematch (#28).** The last count ends in
  «Ver el final»; a match won by the points of a «no quiero», which has no
  count, goes there at once. `EndView` says who won, the final score in
  amarracos and how the match went («14 manos · con un órdago»), then
  «Revancha» (the same bots in the same seats and the same rules, a new
  deal) or «Volver al inicio». The matrix and the goldens cover a match won
  in the count and one lost to an órdago.
- **2026-09-28 · The app plays at the new table.** «Empezar partida» opens
  `TablePage`: your partner across the table and two rivals picked at
  random among the other personalities (the same seed, the same ones), all
  `StrategicBot`s. The prototype's table and everything only it used are
  gone: `GameScreen`, `MusTable`, its controls and round summary, the old
  theme and the `vibration` plugin (haptics come back with
  `HapticFeedback` in #39).
- **2026-09-28 · The count (#27).** At the end of a hand the table gives way
  to `CountView`:
  - the four hands face up, from the mano on, each with its owner;
  - a line per lance, as the engine counted it: who takes it and with what
    («El Calculador, con R-C-7-6», «Tú, con 31»), why (en paso, querido 2,
    no quiero already counted, sin disputa, órdago, not counted once the
    match is won) with what each hand of the winning pair adds («la 31 3 +
    juego 2»), and its tantos;
  - the score before and after, and who won the match if someone did;
  - «Ver el reparto»: every card thrown away, by whom, and that the 40 add
    up.
  «Siguiente mano» deals the next one. A test plays 40 hands with bots and
  checks that the tantos shown always add up to the engine's total.
- **2026-09-28 · Discards at the table (#26).** While you discard, a tap
  marks a card to throw away (it rises, edged in brass) and another tap
  unmarks it; «Descartar» says how many and can't be pressed with none.
  Each player's bubble says how many it asked for during the discards, and
  «pidió N» stays under its name for the rest of the hand, as a table
  remembers it. Cards come in with a short fade and rise, keyed by card, so
  only the new ones move; with reduced motion they are there at once.
- **2026-09-28 · Your moves at the table (#25).** The table offers exactly
  the engine's legal moves, in the thumb zone:
  - at the mus, mus or no hay mus;
  - opening a lance, paso, envido and órdago, with the amount chosen on the
    table (2, 5, 10 or any other in a sheet);
  - answering, no quiero (with what refusing gives), quiero, raise by any
    amount and órdago; against an órdago, only quiero or no quiero.
  Above the answers, who bet what («La Temeraria envida 5 a la chica»); a
  partner's no quiero that leaves the answer to you reads «Tú decides». The
  órdago only goes off when held for about 0.8 s, its fill showing it; a tap
  shows how, above the button, and screen readers throw it with a long
  press. On short screens the three bots sit in a row, the bet is read in
  the row of the hand and your cards size to the screen's height. An e2e
  plays a whole hand from a stacked deck with the real bots and clock.
- **2026-09-28 · The new table (#24).** `TableScreen` (`lib/ui/table/`)
  draws a match from `MatchController` through `TableView`, a pure reading
  of the engine's state and log from your seat. It shows:
  - the score with amarracos;
  - the row of the hand (mus and the four lances, or the punto), with how
    each went (en paso, querido 2, Nosotros +1, de Ellos, no se juega) or
    what is going on (te toca, envite 5, corrido, descartes);
  - each bot with its name, partner or rival, mano or postre, four cards
    face down and what it just said, which stays until someone speaks in
    the next step; the one whose turn it is is edged in brass;
  - what is bet in the middle;
  - your cards, big, with what they are worth and whether you are mano.
  One live region tells screen readers the lance, whose turn it is and what
  is on the table. The table is a dense board: its text grows up to 130 %
  and the seats scale down to fit short screens; the layout matrix runs it
  in three moments of a hand. The app keeps opening the prototype table
  until the new one can be played: your moves (#25), the discards (#26) and
  the count (#27).
- **2026-09-28 · Start and new match (#23).** The app opens on a Tapete
  start screen (`lib/ui/start/`) with one action, «Nueva partida», and a
  fan of la 31; the new match screen picks the partner among the four bots,
  each with a line on how it plays, and the rules (8 or 4 reyes, a 40 or a
  30), all at their defaults so one tap starts. It opens the prototype
  table until #24. Only what works is on screen: «Continuar» a saved match
  comes with #29, «Cómo se juega», «Ajustes» and the rules' defaults with
  #30, the señas switch with #35. The splash, the fake login, the tabs
  (ranking, shop, social, profile), the made-up ELO, "multijugador
  próximamente" and the table colors that did nothing are gone. Bot
  personalities are an `enum` of numbers; their names and lines are texts
  (`lib/l10n/localized_names.dart`). The layout matrix
  (`test/ui/layout_matrix_test.dart`) starts with these two screens: 8
  devices × 3 text sizes × bold, with Flutter's accessibility guidelines at
  100 %.
- **2026-09-28 · Our own deck, drawn in code (#20).** `PlayingCardView`
  paints the 40 faces and the back from vector art in `lib/ui/cards/` (SVG
  path data read by a small `svgPath`), instead of files generated by a
  script: the same rule, edit the source and never the pixels, without
  assets or an SVG package, sharp at any size. Suits by shape as well as
  color: a coin, a cup, a sword and a club, outlined in the card's ink so
  oros reads on the cream. The number in Young Serif at two corners; pips
  from 1 to 7 laid out as in the classic deck (a test keeps them clear of
  each other and inside the art); the sota is a page in a feathered cap,
  the caballo a horse's head, the rey a crown. Below 64 wide, as in the
  count, only the number and the suit. A card marked to throw away rises
  and is edged in brass; screen readers hear «Rey de oros» or «Carta boca
  abajo». It replaces the prototype's card at the table.
- **2026-09-28 · The UI safety net before the first screen (#22).** It went
  ahead of the deck, which needs goldens. Texts in ARB (template
  `lib/l10n/app_es.arb`, generated `AppLocalizations`). Test helpers in
  `test/helpers/`: real devices from iPhone SE to Pro Max and Android
  compact to tablet, `buildTestApp` for screens and `buildTestComponent`
  for pieces. Goldens on macOS with 1RM's tolerant comparator
  (`test/goldens/`, tag `golden`, job `goldens` required on `master`); the
  first ones, the Tapete components on iPhone SE and Pro, caught "Órdago"
  wrapping on the SE. E2E skeleton in `integration_test/` with one flow from
  opening the app to the table, run by `tool/ci.sh e2e-ios small|large` and
  `e2e-android` and by `tool/ci.sh all`; running them in CI, the local gate
  and the Release workflow are #41. The layout matrix is born with the first screen (#23) on
  these helpers, and the storage and relaunch helpers with #29.
- **2026-09-28 · The Tapete design system (#19).** Tokens in
  `lib/ui/theme/`: the felt and its inks, brass for whose turn it is (as a
  fill or an edge, never as text), maroon for the órdago, the card's cream,
  inks and suit colors, spacing, radii, shadows (only cards and bubbles
  lift) and motion. Young Serif for the score, Alegreya Sans with lining,
  tabular figures for everything else, bundled with their OFL licenses:
  `google_fonts`, which downloaded fonts at run time, is gone, and the
  legacy screens use the bundled faces until they are replaced. Components
  in `lib/ui/widgets/`: `ActionButton` in three kinds that can't be
  mistaken (cream primary, outlined secondary, maroon órdago; 56 tall),
  `LanceChip`, `TableChip`, `SpeechBubble`, `ScoreBoard` with amarracos and
  `Felt`. Tests check AA contrast for every text on its ground and fail on
  literal colors or text styles in `lib/ui/` outside the theme. Oros on the
  cream card stays under 3:1, so the deck (#20) outlines its pips.
- **2026-09-28 · Visual direction: Tapete (#19).** The owner picked it out of
  three directions drawn on the same table (`docs/design/directions/`):
  green felt with grain, cream cards of the classic Spanish deck with its
  real numbers (12 the king, 11 the caballo, 10 the sota) and suits in their
  usual colors, the score in amarracos (a big stone is 5 tantos), cream
  buttons like chips and the órdago in maroon. Young Serif for the score,
  Alegreya Sans for everything else, bundled. From Tanteo it keeps the
  legibility rules: big cards, big numbers, AA contrast. The tokens, fonts
  and components come in #19; the deck (#20) and the icon (#21) follow it.
- **2026-09-28 · The redesign goes first.** Playing the prototype table on
  his iPhone, the owner couldn't follow the game: who speaks, whose turn it
  is, when the mus is cut, who bets, what happened before his turn; buttons
  that look alike, animations that fail, cards he dislikes. So M2 and M3 go
  before the rest of M4, and his points are done criteria of #24, #25 and
  #20. He tests the app for real once the new table is ready (#31).
- **2026-09-25 · A bot that estimates (#33, #34).** `StrategicBot` decides
  from estimates instead of rules of thumb. `Knowledge`
  (`lib/bots/estimate.dart`) deals the hands its seat can't see at random
  from the unseen cards, each again until it agrees with what that player
  declared at pares and juego, and scores a table by its points en paso
  (ours minus theirs if nobody bet). Mus: cut with a positive advantage, the
  mano a little sooner. Discards: the 15 ways are tried on the same 60 deals
  and the best three on 400 more, so that near ties don't flip. Bets: the
  chance of winning the lance against the break-even of the stake (tantos of
  pares and juego included), discounted by 0.12 when a rival has bet; the
  first to answer is more careful if the partner still can; the órdago only
  near the end or when the match is lost anyway, and it is accepted when the
  chance beats that of winning the match by refusing. On 500 matches it
  beats `HeuristicBot` 63.4 % (59.1–67.5) and `RandomBot` 81.4 %; a test
  fails if its lower bound against `HeuristicBot` drops to 50 %, and the CI
  summary now reports that match-up. It plays every bot seat at the table,
  with the personalities' boldness and bluffing. Not used yet: how many
  cards each player asked for.
- **2026-09-25 · The bot arena (#32).** Bots are measured, not judged by
  eye: `playArena` plays every deal twice with the teams swapped (duplicate
  format, so the cards' luck cancels out) and reports the win rate with its
  95 % Wilson interval, plus style per hand (envites, órdagos, mus cut, bets
  without the best hand). Baseline on 500 matches: `HeuristicBot` (El
  Calculador) beats `RandomBot` 74.6 % (70.6–78.2); identical bots 49.8 %.
  A test fails if the heuristic bot's lower bound against random falls
  below 60 %; every CI run adds the report to the `test` job summary. The
  bots of M4 have to beat `HeuristicBot` in the arena to replace it.
- **2026-09-25 · The legacy table on the new engine (#17).** Until the
  redesign, the prototype table draws `MatchController`: it offers only the
  engine's legal moves, shows what each player said from the log, and ends
  every hand with the engine's count. `HeuristicBot` ports the sensible rules
  of the old bot (cut with a good hand, keep kings, aces and pairs, bet by
  strength) with personalities as numbers, never names; the old engine, bot
  and their tests are gone. "La Real" left the match setup: it was never
  implemented. The setup defaults to 8 kings, as the spec says.
- **2026-09-25 · Time lives in the match controller (#16).**
  `MatchController` owns a match: it takes the human's moves (ignoring late
  taps out of turn), lets one bot at a time move after its thinking pause
  (slow 1.8 s, normal 1.1 s, fast 0.45 s) and saves after every move. Time
  comes from an injected `Scheduler`; tests move a `ManualScheduler` by hand
  and never wait. The match store is in memory until #29 puts it on disk,
  but it already goes through JSON.
- **2026-09-25 · The match and its count (#14).** `MatchState` holds only
  the score at the deal, the hand and, at the end, the winner and how
  (count, "no quiero" or órdago); the count is computed from the finished
  hand, never stored, so a saved match can't disagree with it. The count
  gives, per lance, who takes it, whose hand wins, why, and the points of
  the envite apart from those of pares, juego or punto: what the count
  screen (#27) shows. An accepted órdago decides the match before any
  pending lance is counted.
- **2026-09-25 · The hand as a state machine (#13).** `play(state, seat,
  move)` returns a new `HandState`; `legalMoves` is all the UI and the bots
  may offer, and an illegal move throws. Declarations of pares and juego are
  events the engine emits (always true), not moves. The state keeps a public
  log of everything the table sees: the UI draws the current lance from it
  and bots remember from it; hidden cards never go in it. Every state
  survives JSON, which is what saving a match will use.
- **2026-09-25 · Randomness is a value (#12).** The engine carries its random
  source in the match state: a 32-bit mulberry32 generator stored as one
  number, so applying an action stays a pure function, a match replays
  exactly from its seed and a saved match resumes the same shuffles. A test
  pins the sequence against an independent implementation: changing it
  breaks saved matches and regression seeds.
- **2026-09-25 · Rules (#11).** `docs/RULES.md` is the spec the engine
  implements: every rule has an id its test names, and the examples and whole
  hands in it are test cases. Defaults as the rulebooks say (8 reyes, 40
  points, mus corrido on the first hand, no 31 real, no deje); 4 reyes and 30
  points as options. All four hands are shown at the count, not only the ones
  that decide it (transparency, #27). Señas get their own section with #35.
- **2026-09-25 · v1 scope (#4).** One human and three bots, offline, no
  account, Spanish, no ads mid-hand, no coins or bets with value (most Mus
  apps are PEGI 18 for "simulated gambling"). Default rules as the rulebooks
  say: 8 reyes, 40 points, mus corrido on the first hand, no 31 real, no extra
  deje; 4 reyes and 30 points as options. Señas between partners and
  consulting the partner are in v1 (pending the owner's confirmation):
  incoherent señas are the main complaint about the only big offline rival.
  Online play is the most requested thing after that, and the most expensive:
  after v1, with the engine ready for it. Evidence and scope in
  `docs/PRODUCT.md`.
- **2026-09-25 · Correct before pretty.** M1 ends with the current table
  playing on the new engine (#17), so the app follows the rules long before
  the redesign lands.
- **2026-09-25 · Naming.** Code is in English; Mus terms without an English
  equivalent stay in Spanish (mano, postre, envido, órdago, grande, chica,
  pares, juego, punto, señas).
- **2026-09-25 · Cleanup (#3).** Removed what nobody could reach or use: the
  mock setup and table screens, the simulated login, the generated deal sound
  (and `audioplayers`/`path_provider`), and the Linux, macOS, Windows and web
  targets: the app ships on iPhone and Android phones. App id
  `dev.larri.masmus`, following `dev.larri.onerm`. The README's screenshots
  were concept mockups, not the app; they now live in `docs/design/concept/`
  as the original vision, without Git LFS. What the player sees (fake tabs,
  made-up ELO, login button) goes with the redesign (#23).
- **2026-09-25 · CI (#2).** Pull requests run `analyze` (format + analyzer)
  and `test` (unit and widget tests in random order, line coverage in the job
  summary); both are required on `master`, which is protected (up to date,
  linear history, admins included). Release builds (Android app bundle, iOS
  without signing) run after every merge in **Builds** and locally with
  `tool/ci.sh all`, not on pull requests, as in 1RM. Flutter is pinned to
  3.47.5 in the workflows. iOS uses Swift Package Manager only (CocoaPods
  removed) and the UIScene lifecycle. The analyzer is 1RM's strict setup plus
  `unawaited_futures`, `cancel_subscriptions`, `close_sinks` and
  `directives_ordering`. Dependabot opens one grouped PR a week for pub and
  for Actions.
- **2026-09-25 · Legacy is replaced, not extended.** The prototype (engine in
  `lib/core/game`, screens in `lib/screens`) has rule bugs, string-typed
  actions, unseeded randomness and turn logic inside widgets. New code goes
  into the target layout in AGENTS.md → Architecture; each milestone deletes
  the legacy parts it replaces, together with their tests.
- **2026-09-25 · Test strategy.** Rules are specified in `docs/RULES.md` and
  each rule has a named test; the engine is driven by stacked decks and
  scripted actions (scenario tests) and by thousands of seeded bot-vs-bot
  matches checked for invariants (simulation tests). Bots get decision tests
  and a benchmark against baseline bots. From the first redesigned screen on,
  the UI gets the same net as 1RM: layout matrix, goldens and e2e flows.
- **2026-09-25 · Same way of working as 1RM.** Issues in milestones, one
  branch and PR per issue, squash merge with green checks, project state in
  this file, `continue` skill to resume.

## Where things live

| What | Where |
|---|---|
| App code | this repo; architecture and rules in AGENTS.md. Engine `lib/game/`, bots `lib/bots/`, match controller `lib/controllers/`, services `lib/services/`, UI `lib/ui/`, texts `lib/l10n/` |
| Product: players, needs, v1 scope, sources | `docs/PRODUCT.md` |
| Rules of the game | `docs/RULES.md`: rule ids `R-…`, examples `E-…`, whole hands `S-…` |
| CI | `.github/workflows/`: `flutter.yml` (PR checks: `analyze`, `test`, `goldens` on macOS), `builds.yml` (release builds on `master`), `e2e.yml` (e2e on 2 iPhones and 2 Android APIs, release smoke; after merges, nightly, tags), `release.yml` (`v*` tags, ends uploading to Play), `play.yml` (signed bundle and store listing to Google Play, by hand or from Release), `testflight.yml` (signed `.ipa` to TestFlight, by hand); `tool/ci.sh` runs the same locally; gates and releasing in `docs/RELEASING.md` |
| Branch protection | `master`: required `analyze`, `test`, `goldens` and `local-e2e` (reported by `tool/ci.sh all`); up to date with `master`; linear history; applies to admins; squash merge only, branches deleted on merge |
| Chance of winning a juego | `lib/bots/match_chance.dart` (constants per target), measured and refitted by `lib/bots/match_chance_fit.dart` and `just refit` / `just drift` |
| Bot measurements | `tool/eval.dart` and `tool/eval/` (arena, mirror, refit, drift, the set of an issue; `ref@REF` bots), on every core through `lib/bots/evaluation.dart`; recipes in `justfile`; cache and lock in `.git/eval/`; design and measurements in `docs/bot-evaluation.md`. `tool/arena.dart` and `tool/match_chance.dart` are aliases |
| Agent skills | `.claude/skills/` (`.agents` symlink), third-party ones pinned in `skills-lock.json` |
| App ids | bundle id / applicationId `dev.larri.masmus`; display name «Más Mus» |
| Icon and splash | `test/goldens/branding_test.dart` → `assets/branding/` → `dart run flutter_launcher_icons` and `dart run flutter_native_splash:create` |
| Design references | `docs/design/concept/`: the original concept mockups (online, rankings, señas guide). A vision, not the app |
| Wireframes of v1 | `docs/design/wireframes/index.html` (source) and one PNG per state, rendered by `tool/render_wireframes.sh`; edit the HTML and re-run, never the PNGs |
| Deck | `lib/ui/cards/`: suit and figure art (`card_art.dart`), pip layouts, `PlayingCardView`; goldens `deck.png`, `deck_compact.png`, `card_states.png` |
| Settings | `settings.json` next to the saved match (`SettingsController.open`) |
| Sounds | `assets/sounds/` (Kenney's Casino Audio, CC0, converted to AAC), played by `lib/services/sounds.dart` |
| Version and links | `lib/ui/about/about_screen.dart` (`appVersion`, `appBuild`, `masmus.larri.dev`, `info.masmus@larri.dev`); bump the version there and in `pubspec.yaml` together |
| Store listings | `fastlane/` (texts and images, see its README); images drawn by `test/goldens/store_test.dart` and `branding_test.dart`, copied by `tool/store_images.sh` |
| Website | `clarriu97/masmus-landing` → `masmus.larri.dev` (Cloudflare Workers, deploys on push) |
| Saved match | `match.json` in the app's support directory (`MatchStore.open`); unreadable ones renamed `match.unreadable-<time>.json` beside it |
| Texts | `lib/l10n/app_es.arb` (Spanish, the template); `AppLocalizations` is generated next to it |
| Goldens | `test/goldens/golden_test.dart`, PNGs in `test/goldens/goldens/`; regenerate on macOS and review the diff |
| Screens | `lib/ui/<feature>/`: `start/` (start and new match), `table/` (the table and `TableView`); layout matrix `test/ui/layout_matrix_test.dart`, table fixtures `test/helpers/table.dart` |
| E2E flows | `integration_test/app_test.dart` (single entry point) and `integration_test/flows/` |
| Design system | `lib/ui/theme/` (Tapete tokens and `ThemeData`), shared components in `lib/ui/widgets/` (golden: `test/goldens/goldens/components.*.png`), fonts in `assets/fonts/` with their OFL licenses (registered in `main.dart` for the licenses page), subset by `tool/subset_fonts.sh` from the full ones in `assets/fonts/source/` |
| Visual directions | `docs/design/directions/`: Tapete (chosen), Noche and Tanteo on the same table (#19), source `index.html` and one JPG each |
| Sister project | `clarriu97/1rm-mobile-app`: same owner, same way of working, reference for CI and testing |
