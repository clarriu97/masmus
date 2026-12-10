Status: implemented

# The bots size their envites (#141)

## Objective

Every envite and raise of `StrategicBot` is 2 (`Envido(minEnvido)`), while
the table offers the human 2, 5, 10 or any amount (#25). The owner: there
is no fixed rule; sometimes a bigger envite is a bluff and sometimes good
cards, and he wants the bots to bet more than 2 from time to time. The issue
asks for research first, sizes through boldness and bluffing (never by
name), and a big envite that doesn't become a tell. Carried from #137: the
break-even of an answer adds constant tantos for the combinations (2 at
pares, 4 at juego, 0 at the punto), and the read ignores the size of the
envite (`betSignal` 0.24 for a 2 or a 10).

**Findings in one paragraph.** No source gives a sizing rule; the rules
allow any amount and the advice is to vary it so it tells nothing. On the
bots, **the answering side decides everything**. Today's answerer accepts
a 10 with the reads it accepts a 2 with: big envites with only strong cards
beat it (53.4 % with every read of 0.9 or more sized at 10), and everything
else that sizes up loses (44.9–49.3 %). An answerer that discounts its read
by the size of the envite closes that hole, but discounting too much makes
it fold to big bluffs: a rival that envida 10 every time beats the answerer
of k 0.12 per doubling (51.4 %). The minimax is **k 0.06 per doubling**
(a 5 takes 0.32 off the read instead of 0.24, a 10 0.38), whose worst case
over four sizing styles is 49.6 %. The correct combinations of #137 never
change a decision between bots, even against 5s and 10s, and alone they
lose a little against strong 10s (49.9 %): they belong with the size
signal. With that answer in place, the sizing rules are close to even
against `master` (49.5–50.9 %, except El Farolero sizing 10s: 46.5–48.7 %),
**and every one that sizes often makes
matches shorter**: accepted 10s are worth 10. The only sizing that keeps
matches within 0.05 hands of `master` is a small one: an envite of 5 for a
tenth of the strong reads and a tenth of the bluffs (4–5 % of envites),
even against `master` (49.8–50.3 %) and as long within 0.02–0.05 hands.
Strictly, every sizing measured shortens matches a little; only the
answering fix alone leaves them exactly as they are.

## Research

Searched in Spanish and English on 2026-12-10 (rulebooks, strategy sites,
forums, app pages); the full notes, with every URL, are in the shared notes
of this milestone. What bears on the rule:

- **Any amount from 2 up, and raises of any amount from 2.** «el mínimo,
  que es de dos tantos», «cinco» o «envido cinco» ([Wikipedia ES](https://es.wikipedia.org/wiki/Mus));
  «con un mínimo posible de 2 piedras», «envido 10»
  ([Ludoteka](https://www.ludoteka.com/mus.html),
  [reglas](https://www.ludoteka.com/games/mus/rules)); «I bet 5», raises
  «by at least 2» ([Pagat](https://www.pagat.com/vying/mus.html)); also
  [ordago.club](https://www.ordago.club/mus/envites-del-mus) and
  [cccj.es](https://www.cccj.es/reglaments/mus.htm). Some tables cap
  envites at 40, «con 40 sobre la mesa ya solo queda el órdago»
  ([barajamos](https://barajamos.com/mus/reglas)); in Asturias an envite
  over 40 counts as 2 (Wikipedia ES). `docs/RULES.md` (R-ENV-1, R-ENV-3)
  already says this; the engine needs no change.
- **«Envidar lo que falta» is not a Mus bet.** No rulebook defines it.
  «Falta envido» belongs to Truc, whose guide calls it a move of the
  desperate ([uv.es](https://www.uv.es/salvagim/vozenv.htm)); in Aragón
  «apostar ¡todas! no equivale órdago» (Wikipedia ES), an ordinary envite
  settled at the count; [ordago.club](https://www.ordago.club/mus/glosario-del-mus)
  glosses the órdago itself as «todo lo que falta». No source sizes an
  ordinary envite by what is left.
- **Near the end, the advice is the órdago, not a sized envite**: the pair
  far behind should «evitar los envites simples»
  ([casino.es](https://www.casino.es/mus/trucos-para-jugar-al-mus/)), and
  órdago when the rivals need 2–3
  ([mustembleque](https://www.mustembleque.es/index.php?option=com_content&view=article&id=19&Itemid=153),
  [mustotal](https://mustotal.com/jugar-al-mus/frases-de-mus/)); the pair
  close to the target should go carefully with envites and órdagos
  ([rulebook](https://bandomovil.com/userFiles/52/52BzfReglasMus.pdf)).
  The bots already do this (#133, #132).
- **What a size says.** Small envites test the rivals «sin excesivo
  compromiso» ([maratonesdemus](http://maratonesdemus.blogspot.com/p/articulos-mus.html));
  a big one is meant to make them fold, «ponle una cifra incómoda»
  ([mustotal](https://mustotal.com/jugar-al-mus/frases-de-mus/)); always
  betting big with good cards gets read quickly (a betfair blog, seen only
  through a search summary: the page refused the fetch). Table slang names
  sizes and spreads them over lances to hide where the good hand is:
  «la mano de un niño» is 5, «el brinco» 3/4/5 at grande, chica and pares,
  «antanares» 2/3/4 ([mustembleque](https://www.mustembleque.es/index.php?option=com_content&view=article&id=19&Itemid=153)).
  **No source says that a big envite reads as strength or as a bluff**:
  both happen, and varying it is the point, as the owner says.
- **No data on sizes.** Ludoteka's statistics of rated games
  ([estadísticas](https://www.ludoteka.com/juegos/mus/mus-8-reyes/estadisticas?lang=es),
  read from the data behind its charts on 2026-12-10) cover mus per hand,
  how juegos end, órdagos and tantos by lance, but nothing on envite
  amounts or how often they are accepted. No paper or thesis reports bet
  sizes. An open-source Mus game offers quick buttons for 2 and 3 and a
  slider up to 19 ([Ordago](https://github.com/davidsnhz/Ordago)); nothing
  was found on what other apps' bots bet.

**No source found** for: «lo que falta» as a Mus bet; any statistic of
envite sizes or of the share above 2; a reading of big envites as strength
or bluff; sizing an envite by the score.

**A rule from arithmetic, not from a source.** Against an opening envite
of S with nothing accepted before, refusing pays 1 and accepting risks S:
the answerer's break-even is (S − 1)/(2S + C), C the combinations
(R-ENV-6, R-REC-3 to R-REC-5). For the answerer to gain nothing from
calling or refusing, the bettor's bluffs must be that share of its envites
of S: 25 % of the 2s, 40 % of the 5s, 45 % of the 10s at grande and chica.
For a bluff to gain nothing, the answerer must accept 1/(S + 1) of them:
33 % of the 2s, 17 % of the 5s, 9 % of the 10s. Bigger envites need more
bluffs, not fewer; and an answerer that accepts a 10 less than one time in
eleven can be bluffed every time. The measurements below agree with both.

## How it was measured

All through `tool/eval.dart`, 20,000 matches a run (10,000 duplicate pairs
in the arena), seeds from 0, to 40 unless said; arena intervals from the
pairs (#151). The prototypes are knobs of `StrategicBot`, not committed:

- **Sizing modes**, opening a lance only (raises stay 2): `strong` (an
  envite of S when the read is at least `bigAt`), `bluff` (the random
  bluffs at S), `both` (each with `bigShare`), `persona` (strong reads with
  `bigShare`·2·boldness, bluffs with `bigShare`·2·bluffing), `left` (the
  points the pair still needs, 3 to 10, with a strong read or a bluff).
- **Answer fixes**: `combos`, #137's right break-even (the tantos of both
  pairs' combinations over the deals the answerer's pair wins, from the
  same samples as `winChance`; 2 at the punto); and the **size signal**,
  each rival envite of the lance taking `betSignal + k·log₂(S/2)` off the
  read instead of `betSignal` (k 0 is today).
- **A probe** in `MirrorTally`: the size of every opening envite, whether
  its pair had the best hand (a bluff, as the arena defines it), how the
  last answerer met it, the tantos of the envite per opening for the
  bettor, and the answerer's own read (its own random stream, so decisions
  don't move) against how often its pair had the best hand, by size.
- **Fixed answerers against sizers**: two prototypes in one arena through
  `ref@` commits that were never branches, so both sides open the same way
  and differ only in how they answer, or answer alike and differ in how
  they open.
- **Exploits**, each a `StrategicBot` that answers envites above 2 by a
  fixed rule: always «no quiero» (`refusebig`), always «quiero»
  (`acceptbig`), or «quiero» only with a read of 0.7 (`strongbig`, a big
  envite read as strength).

Pitfall found on the way: `tool/eval/cache.dart` follows only imports
named `[a-z_]+.dart`; a prototype file named `proto141.dart` wasn't part
of the cache key and every run read back `master`'s result. The prototype
files were renamed; worth a follow-up so the cache follows any file name.

## Today's answerer against bigger envites

El Calculador opening with 5 or 10 instead of 2, against `ref@master`, and
its mirror matches, where the answers are `master`'s:

| Opens with S | vs `ref@master` | Hands (mirror) | Envites > 2 | Last answerer accepts S / 2 | Envite tantos per opening of S |
|---|---|---|---|---|---|
| `master` | 50.0 % | 8.72 | 0 % | — / 11.3 % | — (2: +0.78) |
| 5, value envites | 49.0 % (48.7–49.4) | 7.75 | 91.6 % | 8.8 / 20.2 % | +0.80 |
| 5, bluffs | 49.3 % (49.1–49.5) | 8.62 | 6.5 % | 10.5 / 11.1 % | −0.23 |
| 5, both | 48.2 % (47.8–48.5) | 7.67 | 98.1 % | 9.0 / — | +0.73 |
| 10, value envites | 46.3 % (45.8–46.8) | 6.66 | 91.4 % | 7.0 / 21.0 % | +0.68 |
| 10, bluffs | 48.1 % (47.9–48.4) | 8.48 | 6.5 % | 7.8 / 11.1 % | −1.03 |
| 10, both | 44.9 % (44.4–45.4) | 6.53 | 97.7 % | 7.1 / — | +0.57 |
| 5, reads ≥ 0.9 | 51.8 % (51.5–52.1) | 8.33 | 38.2 % | 8.7 / 12.0 % | +1.23 |
| 10, reads ≥ 0.9 | 53.4 % (53.1–53.8) | 7.79 | 38.3 % | 6.9 / 12.0 % | +1.46 |
| 5, reads ≥ 0.8 | 51.1 % (50.8–51.5) | 8.04 | 62.7 % | 9.1 / 12.0 % | +1.03 |
| What is left (3–10), reads ≥ 0.8 and bluffs | 49.6 % (49.5–49.8) | 8.66 | 3.4 % | 9.6–12.5 % | +0.29 to +0.63 |

- **Today's answerer hardly reads the size**: it accepts 7–11 % of 5s and
  10s against 11 % of 2s, the break-even and the floor of #93 moving it a
  little. So value envites of 5 or 10 get refused as often as 2s and are
  called only by the hands that beat them, and bluffs of 5 or 10 are called
  as often and lose more: both lose.
- **Only very strong reads gain**, and through the hole in the answer: a
  read of 0.9 or more sized at 10 has the best hand 97 % of the time, and
  the answerer still calls it with what it calls a 2 with. Its own read is
  far off: against those 10s, a read of 0.84 wins 21 % of the time, 0.95
  wins 61 % (against a 2: 77 % and 96 %). A rule that sizes only strong
  cards wins because today's bots can't tell, which is the tell the issue
  forbids, and matches lose up to a hand.
- **A 2 becomes a tell too**: when every value envite is 5, an envite of 2
  is a bluff 69 % of the time, and the answerer facing it has the best hand
  half the time with a read of 0.03.
- **What is left** sizes so seldom (3.4 %) that it changes little, and
  loses.

## The answering side

**Alone, with every envite at 2, neither fix changes a decision**: both
play exactly `master`'s matches (50.0 %, every pair split): the correct
combinations as #137 showed, and the size signal because log₂(2/2) = 0.
`HeuristicBot` bets 2 too, so the fix plays `master`'s matches against it
as well: 66.3 % (65.7–67.0) with k 0.06, as `master` (#140). Only
`RandomBot` (2 to 10) and a person bet more today.

**Against bigger envites**, a fixed answerer against `master`'s answerer,
both opening alike (El Calculador; S at reads ≥ 0.9, or «balanced»: reads
≥ 0.9 and bluffs, each sized half the time):

| Answer | vs 5 at reads ≥ 0.9 | vs balanced 5 | vs 10 at reads ≥ 0.9 |
|---|---|---|---|
| combos only | 50.0 % (50.0–50.0) | 50.0 % (50.0–50.0) | 49.9 % (49.8–49.9) |
| k 0.06 | 50.9 % (50.6–51.1) | 50.1 % (49.9–50.3) | 53.1 % (52.8–53.4) |
| k 0.12 | 51.5 % (51.2–51.8) | 50.2 % (50.0–50.5) | 53.8 % (53.5–54.2) |
| combos, k 0.12 | 51.5 % (51.2–51.8) | 50.2 % (50.0–50.5) | 53.8 % (53.4–54.2) |
| combos, k 0.24 | 52.1 % (51.8–52.4) | 50.0 % (49.7–50.3) | 53.2 % (52.8–53.6) |

The correct combinations lower the break-even, so alone they accept more
against envites whose size they don't read: they lose a little against
strong 10s and only make sense with the size signal.

**How much size signal**: an answerer that opens with 2 only, with combos
and k, against four ways of sizing (each opponent answers as `master`):

| k | 10 at reads ≥ 0.9 | 10 on every bluff | 10 on every envite | Balanced 10 | Worst |
|---|---|---|---|---|---|
| 0 (today) | 46.4 % (46.0–46.8) | 51.9 % (51.7–52.2) | 55.1 % (54.6–55.6) | 49.5 % (49.0–49.9) | 46.4 % |
| 0.03 | 48.1 % (47.7–48.4) | 51.2 % (50.9–51.4) | 55.2 % (54.7–55.7) | 49.8 % (49.4–50.3) | 48.1 % |
| **0.06** | 49.6 % (49.3–49.9) | 50.5 % (50.2–50.7) | 53.9 % (53.4–54.4) | 50.1 % (49.7–50.6) | **49.6 %** |
| 0.12 | 50.5 % (50.2–50.8) | 49.1 % (48.9–49.3) | 48.6 % (48.2–49.1) | 50.0 % (49.5–50.4) | 48.6 % |

The more the size counts, the better against big envites with good cards
and the worse against big bluffs, as the arithmetic says: k 0.12 accepts
2.4 % of 10s, under the one in eleven that makes bluffing unprofitable.
**k 0.06** loses least against the worst of them and is the value carried
into the sizing variants.

## Sizing variants, on the fixed answer

Each with combos and k 0.06 (the screening at k 0.12 in brackets), against
`ref@master` (whose answer reads no size), each personality against its
own; mirror hands against `master`'s: El Calculador 8.72 to 40 and 6.44 to
30, El Prudente 8.73, La Temeraria 8.66, El Farolero 8.59.

| Variant | Envites > 2 | El Calculador | to 30 | El Prudente | La Temeraria | El Farolero | vs `HeuristicBot` | Hands C / P / T / F | to 30 (C) |
|---|---|---|---|---|---|---|---|---|---|
| `master` | 0 % | — | — | — | — | — | 66.3 % (65.7–67.0) | 8.72 / 8.73 / 8.66 / 8.59 | 6.44 |
| Answering fix alone | 0 % | 50.0 % (50.0–50.0) | 50.0 % | 50.0 %¹ | 50.0 %¹ | 50.0 %¹ | 66.3 % (65.7–67.0) | as `master`¹ | 6.44¹ |
| 10, balanced: half the reads ≥ 0.9, half the bluffs | 22.4 % | 50.5 % (50.0–50.9) | 50.4 % (50.0–50.9) | 50.9 % (50.5–51.4) | 50.4 % (50.0–50.9) | **48.7 %** (48.2–49.2) | 69.5 % (68.9–70.1) | **8.44 / 8.56 / 8.24 / 8.09** | 6.24 |
| 10 by personality: reads ≥ 0.9 with 0.5·2·boldness, bluffs with 0.5·2·bluffing | 21.1 % (P 8.8, T 34.1, F 38.8) | 50.7 % (50.3–51.2) | 50.7 % (50.3–51.2) | 50.5 % (50.0–50.9) | 53.0 % (52.5–53.5) | **46.5 %** (46.0–47.0) | 70.6 % (70.0–71.2) | **8.47 / 8.67 / 8.05 / 7.80** | 6.26 |
| 5, balanced, a quarter | 11.2 % | 50.0 % (49.6–50.4) | 50.1 % (49.7–50.5) | 50.3 % (49.9–50.7) | 50.1 % (49.7–50.5) | 49.5 % (49.0–49.9) | 66.7 % (66.1–67.3) | 8.65 / 8.67 / 8.58 / 8.47 | 6.39 |
| **5, balanced, a tenth** | 4.5 % | 49.8 % (49.4–50.3) | 50.0 % (49.6–50.4) | 50.3 % (49.9–50.7) | 49.9 % (49.5–50.3) | 49.9 % (49.5–50.4) | 66.4 % (65.8–67.0) | 8.70 / 8.71 / 8.63 / 8.54 | 6.42 |

¹ By construction: with every envite at 2 the fix changes no decision, so
the matches are `master`'s; measured for El Calculador to 40.

To 30, the other personalities: 10 balanced 50.6 / 50.4 / 49.0 % (P / T /
F), 10 by personality 50.2 / 52.0 / 47.0 %, 5 a quarter 50.1 / 50.0 /
49.7 %, 5 a tenth 50.0 / 49.9 / 49.8 %.

**Hands per match against `master`** (within 0.05 is the bar the
milestone keeps): 10 balanced −0.28 / −0.17 / −0.42 / −0.50; 10 by
personality −0.25 / −0.06 / −0.61 / −0.79; 5 a quarter −0.07 / −0.06 /
−0.08 / −0.12; **5 a tenth −0.02 / −0.03 / −0.03 / −0.05**, and −0.02 to
30. Only the last stays within 0.05, El Farolero at the edge.

What the mirror says of the sized envites (El Calculador / El Farolero):

- **They are refused**: the last answerer, with the fix, accepts 5–8 % of
  the 5s and 10s against 11–16 % of the 2s; an accepted 10 is worth 10, and
  that is where the shorter matches come from (8.13 tantos a hand with 10
  balanced, 7.93 with 5 a tenth, 7.91 in `master`).
- **They are no tell**: bluffs are 13.6–14.1 % of El Calculador's 5s
  against 17 % of its 2s, 27.9–28.3 % of El Farolero's sized envites
  against 24 % of his 2s. The balanced variants keep size from saying much
  either way.
- **More matches end by the count**: 53.0 % with 5 a tenth, 54.5 % with
  10 balanced, 52.2 % in `master`.

The screening at k 0.12, El Calculador only (against `ref@master`, against
the fixed answer without sizing, mirror hands): 5 at reads ≥ 0.9 51.8 % /
50.2 % / 8.62; 5 balanced at half 50.3 % / 50.1 % / 8.66; 10 balanced at
half 50.5 % / 50.0 % / 8.70; what is left 49.6 % / 50.0 % / 8.71; 5 by
personality 50.4 % / 49.9 % / 8.67. At k 0.12 matches stay longer because
the answerer refuses more, but that answer folds to big bluffs (above).
Against an answerer that reads size, no sizing wins anything (49.9–50.2 %).

### Exploits

Each sized bot against the same bot that answers envites above 2 by a
fixed rule (its win rate; below 50 % the exploit pays), El Calculador / El
Farolero:

| Variant | Always «no quiero» | Always «quiero» | «Quiero» only with a read of 0.7 |
|---|---|---|---|
| 10 balanced | 50.8 % / 53.6 % | 70.1 % / 62.9 % | 50.6 % / **48.7 %** |
| 10 by personality | 50.3 % / 56.7 % | 71.5 % / 61.7 % | 51.0 % / **47.3 %** |
| 5 a quarter | 50.1 % / 51.5 % | 56.0 % / 53.3 % | 50.0 % / 49.8 % |

Intervals ±0.2–0.5. Refusing every big envite or accepting every one
loses. Reading a big envite as strength beats El Farolero's 10s: his
sized envites are 28–33 % bluffs and the fixed answer calls them less
than a rival who only calls strong; at 5 and a quarter it is even. 5 a
tenth sizes too seldom for these checks to tell anything; they were not
run.

**The answering fix against `RandomBot`**, which envida 2 to 10 at random
(the size means nothing): 84.7 % (84.2–85.2) today, 83.8 % (83.3–84.3)
with k 0.06, 82.9 % (82.4–83.4) with k 0.12. Against bets whose size says
nothing, discounting by size costs a little; that is the price of not
being beaten by big envites that do say something.

## What it means against a person

- **Answering.** Today a person who envida 10 only with very good cards
  wins against the bots as if they couldn't tell: they call a 10 with the
  reads they call a 2 with (the bots win only 46.4 % against a bot that
  does it). With the fix, a 10 takes 0.38 off the read instead of 0.24: the bot
  calls a person's 10 with a clearly better hand than a 2, and refuses
  more. A person who learns that and bluffs 10 every time gains nothing
  (the bots win 50.5 % against a bot that does it); one who envida 10 every
  time loses (53.9 %). A person whose sizes mean nothing gets a bot that
  folds a little too much (0.9 points against `RandomBot`). Nothing here
  was measured against people.
- **Betting.** With 5 a tenth, a bot envida 5 about once every 20 envites,
  with very good cards or as a bluff, in the same proportion as its 2s; the
  table shows it as any other amount. A person can't read a 5 as strength
  or as a bluff, which is what the issue asks and what Mus players advise.
  It doesn't make the bots stronger; it makes them less monotonous. They
  never envida 10, nor what is left, nor raise more than 2.

## Recommendation

**Two PRs, in this order.**

1. **The answering fix**: #137's combinations and the size signal at k
   0.06 (`betSignal + 0.06·log₂(S/2)` per rival envite of S). It changes no
   decision between today's bots (the pins and `matchChance` don't move,
   matches are `master`'s), closes the hole a person could use with big
   envites on strong cards, and is what makes any sizing measurable. Its
   cost: 0.9 points against `RandomBot`.
2. **Sizing, small**: an opening envite of 5 instead of 2 with probability
   0.1, both for strong reads (≥ 0.9) and for bluffs, so size is no tell;
   raises and the envite one tanto short of the target stay 2. Even
   against `master` for every personality (49.8–50.3 %, to 30 49.8–50.0 %),
   66.4 % against `HeuristicBot`, matches within 0.02–0.05 hands. It
   answers the owner's «de vez en cuando» and nothing more: **no sizing
   rule measured makes the bots stronger without making matches shorter**,
   and every one that sizes often shortens them by a quarter to half a
   hand (with 10s) or a tenth (with 5s a quarter of the time).

If the owner wants no shorter matches at all, the honest answer is the
fix alone and **no sizing**: 5 a tenth still loses 0.02–0.05 hands.

Not recommended: sizing by personality (El Farolero loses 46.5 % and
matches lose up to 0.8 hands), sizing by what is left (loses, and no
source supports it), strong reads only (wins only through a hole in the
answer and is the tell the issue forbids), envites of 10 (−0.2 to −0.5
hands).

## Decisions (the owner, 2026-12-10)

1. **The answering fix**: #137's combinations and the size signal at k
   0.06, each rival envite of S taking `betSignal + 0.06·log₂(S/2)` off the
   read.
2. **Sizing, small**: an opening envite of 5 instead of 2 with probability
   0.1, for strong reads (≥ 0.9) and for bluffs alike. Raises and the
   envite one tanto short of the target stay 2; never 10, never what is
   left.
3. **The same share for every personality.**
4. **One PR** with the fix and the sizing as separate commits: the fix
   leaves `decisions_pin_test` and `results_pin_test` as they are; the
   sizing re-records them as a bot change.
5. **Hands per match** may drop by the 0.02–0.05 measured for the small
   sizing.

## Results (built, 2026-12-10)

Both decisions are built, in separate commits on `feat/141-envite-sizing`.

- **The answering fix alone** (`Knowledge.odds` gives the chance and the
  tantos of both pairs' combinations over the deals the answerer's pair
  wins; `StrategicBot.envitedSignal` and `breakEven`) plays exactly as
  `master`: `just arena strategic ref@master`, 20,000 matches, 50.0 %
  (50.0–50.0), 0 / 10,000 / 0 pairs, 8.73 hands; `decisions_pin_test` and
  `results_pin_test` untouched.
- **The sizing** re-records both pins as a bot change.
- **`matchChance` to 30 refitted**, which the draft didn't expect: a moved
  to 0.717 (0.709–0.724), outside the interval of the old 0.704, and the
  strict drift check to 30 failed at deciles 0 and 9. Now 30: a 0.717,
  m 0.095; 40 unchanged (the fit, a 0.720, m 0.083, lands inside). After
  the refit the strict drift check passes to 40 and to 30, and a second
  fit to 30 (a 0.713, m 0.100) lands inside.

Against the bot before (`ref@master`), 20,000 matches each, same deals:

| Personality | To 40 | To 30 | Mirror hands to 40 (`master`) | To 30 (`master`) |
|---|---|---|---|---|
| El Calculador | 49.8 % (49.4–50.3) | 50.1 % (49.7–50.5) | 8.70 (8.72) | 6.42 (6.44) |
| El Prudente | 50.3 % (49.9–50.7) | 50.1 % (49.7–50.5) | 8.71 (8.73) | 6.43 (6.44) |
| La Temeraria | 49.9 % (49.5–50.3) | 50.0 % (49.6–50.4) | 8.63 (8.66) | 6.38 (6.39) |
| El Farolero | 49.9 % (49.5–50.4) | 49.8 % (49.3–50.2) | 8.54 (8.59) | 6.31 (6.34) |

Against `HeuristicBot` 66.4 % (65.8–67.0), the bot before 66.3 %
(65.7–67.0).

Envites that open a lance, mirror matches to 40:

| Personality | Envites of 5 | Bluff, 2 / 5 | Accepted, 2 / 5 | Tantos per accepted envite, 2 / 5 |
|---|---|---|---|---|
| El Calculador | 4.5 % | 16.7 % / 14.1 % | 18.6 % / 10.9 % | 2.10 / 5.00 |
| El Prudente | 4.5 % | 13.5 % / 6.8 % | 15.6 % / 7.5 % | 2.00 / 5.00 |
| La Temeraria | 4.3 % | 19.5 % / 17.2 % | 25.3 % / 14.8 % | 2.16 / 5.00 |
| El Farolero | 5.0 % | 24.3 % / 27.9 % | 24.1 % / 16.6 % | 2.11 / 5.00 |

A 5 bluffs about as often as a 2 for El Calculador and La Temeraria; El
Prudente's 5s are a little more honest and El Farolero's a little less,
since a strong read shares its 5s with the bluffs at the same rate and
the two personalities bluff least and most.

## Canonical decisions for the unit tests

In `test/bots/strategic_bot_test.dart`, hands from explicit cards, a
stacked log, many seeds where there is randomness:

1. **A 10 is not a 2.** El Calculador, last to answer at the grande, with
   a hand whose read accepts an opening envite of 2 but not one of 10: says
   quiero to the 2 and no quiero to the 10 (read − 0.24 above the 2's
   break-even, read − 0.38 below the 10's).
2. **A 2 is answered as today**: every existing answer test keeps its
   result, and `decisions_pin_test.dart` doesn't move with the fix alone.
3. **The punto's break-even counts 2** and pares and juego count the
   tantos of the table: at the punto, against an envite of 5, a read just
   above (5 − 1)/(10 + 2) − margins accepts, where the constant 0 refused.
4. **The issue's test**: with 31 as mano at the juego, 0–0, over 400
   seeds, El Calculador envida 5 some of the time (5–20 % of its envites),
   never another amount but 2 and 5.
5. **Bluffs share the size**: with a weak hand at the grande and a bluff,
   over 400 seeds, some of its bluffs are 5, at about the same share.
6. **Two stays two**: one tanto short of the target the opening envite is
   2; raises are always 2.

## Must not regress

Over 20,000 matches, same deals, `just bot-issue` against `master`:

- ≥ 50 % against `ref@master` to 40 and to 30 within the interval (the
  fix alone: exactly 50.0 %); every personality ≥ 50 % within its interval
  against its own `ref@master`.
- ≥ 65 % against `HeuristicBot`, within or above `master`'s interval.
- The personality orderings of `strategic_bot_test.dart` and each beating
  `RandomBot`.
- Mirror hands per match: no personality shorter than `master` by more than
  0.05, to 40 and to 30 (or exactly `master`'s with the fix alone).
- `just drift` passes, or `matchChance` is refitted; the pins re-recorded
  as a bot change for the sizing PR.

## Done criteria of the issue

- [x] The research (sources with URLs, measurements with n and
      intervals) in this spec.
- [x] Unit test of a canonical decision from the spec (31 as mano at the
      juego, 0–0, sometimes envida more than 2), and the answering tests
      above.
- [x] Arena: envite size distribution per personality, tantos per accepted
      envite and win rate, in the PR and `docs/ROADMAP.md`.
- [x] Must not regress (above): ≥ 50 % against the current `StrategicBot`,
      ≥ 65 % against `HeuristicBot`, orderings kept, each beating
      `RandomBot`.
- [x] Hands per match: the issue asks that it doesn't go down. The fix
      alone keeps it exactly; 5 a tenth lowers it by 0.02–0.05. Which bar
      applies is decision 2.
- [x] `docs/ROADMAP.md` updated in the same PR, with the measurements.
- [x] Follow-up: `tool/eval/cache.dart` follows only imports named
      `[a-z_]+.dart` into the cache key: #165.
