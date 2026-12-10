import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmus/bots/bot.dart';
import 'package:masmus/bots/estimate.dart';
import 'package:masmus/game/cards.dart';
import 'package:masmus/game/deck.dart';
import 'package:masmus/game/game_random.dart';
import 'package:masmus/game/hand_state.dart';
import 'package:masmus/game/hand_value.dart';
import 'package:masmus/game/match.dart';
import 'package:masmus/game/move.dart';
import 'package:masmus/game/rules.dart';
import 'package:masmus/game/table.dart';

import '../game/scenario.dart';

Knowledge _knowledge(
  Map<int, String> hands, {
  List<(int, Move)> moves = const [],
  int mano = 0,
}) {
  var match = MatchState(
    rules: const Rules(),
    score: const [0, 0],
    handNumber: 1,
    hand: dealt(hands, mano: mano),
  );
  for (final (seat, move) in moves) {
    match = match.play(seat, move);
  }
  return Knowledge.of(SeatView.of(match, 0));
}

double _grande(String hand) => _knowledge({
  0: hand,
  1: '4 5 6 7',
  2: '4 5 6 7',
  3: '4 5 6 7',
}).winChance(Lance.grande, Random(0), samples: 400);

void main() {
  test('deals the other hands from the cards this seat has not seen', () {
    final knowledge = _knowledge({
      0: 'R R 5 4',
      1: '1 4 5 6',
      2: '6 7 S C',
      3: 'C C 7 6',
    });
    final random = Random(0);
    for (var i = 0; i < 200; i++) {
      final others = knowledge.sampleOthers(random);
      final dealt = [for (final hand in others.values) ...hand];
      expect(others.keys, unorderedEquals([1, 2, 3]));
      expect(dealt.toSet(), hasLength(12));
      expect(dealt, everyElement(isNot(isIn(knowledge.cards))));
    }
  });

  test('deals hands that agree with what each seat declared', () {
    final knowledge = _knowledge(
      {0: 'R R 5 4', 1: '1 4 5 6', 2: '6 7 S C', 3: 'C C 7 6'},
      moves: [
        (0, const NoHayMus()),
        for (final seat in [0, 1, 2, 3, 0, 1, 2, 3]) (seat, const Paso()),
      ],
    );
    expect(knowledge.declared, {
      (0, Lance.pares): true,
      (1, Lance.pares): false,
      (2, Lance.pares): false,
      (3, Lance.pares): true,
    });
    final random = Random(0);
    for (var i = 0; i < 200; i++) {
      final others = knowledge.sampleOthers(random);
      expect(HandValue(others[1]!, const Rules()).hasPares, isFalse);
      expect(HandValue(others[2]!, const Rules()).hasPares, isFalse);
      expect(HandValue(others[3]!, const Rules()).hasPares, isTrue);
    }
  });

  test('four kings always win the grande for the mano', () {
    expect(_grande('R R R R'), 1);
  });

  test('better hands win the grande more often', () {
    expect(_grande('R C 7 5'), greaterThan(_grande('4 5 6 7') + 0.1));
  });

  test(
    'the advantage en paso is large with four kings and negative with nothing',
    () {
      double advantage(String hand) => _knowledge({
        0: hand,
        1: '1 1 6 S',
        2: '1 1 6 S',
        3: 'C C 6 S',
      }).advantage(Random(0), samples: 400);
      expect(advantage('R R R R'), greaterThan(2));
      expect(advantage('4 5 6 7'), lessThan(0));
    },
  );

  group('whoever cut the mus', () {
    const hands = {0: 'R C 6 5', 1: '4 5 6 7', 2: '4 5 6 1', 3: 'S 7 6 4'};

    double worthCuttingRate(Knowledge knowledge, int seat) {
      final random = Random(1);
      var worth = 0;
      for (var i = 0; i < 400; i++) {
        final hand = knowledge.sampleOthers(random)[seat]!;
        if (worthCutting(HandValue(hand, const Rules()))) {
          worth++;
        }
      }
      return worth / 400;
    }

    test('is dealt a hand worth cutting with far more often than someone '
        'who asked for mus', () {
      final cut = _knowledge(
        hands,
        moves: [(0, const Mus()), (1, const NoHayMus())],
      );
      expect(cut.cutter, 1);
      expect(cut.rivalCut, isTrue);
      final cutter = worthCuttingRate(cut, 1);
      final other = worthCuttingRate(cut, 3);
      expect(cutter, greaterThan(other + 0.3), reason: '$cutter vs $other');
    });

    test('the mano cuts looser, so its cut says less', () {
      final byMano = _knowledge(hands, mano: 1, moves: [(1, const NoHayMus())]);
      final bySecond = _knowledge(
        hands,
        moves: [(0, const Mus()), (1, const NoHayMus())],
      );
      expect(
        worthCuttingRate(byMano, 1),
        lessThan(worthCuttingRate(bySecond, 1)),
      );
    });

    test('a rival who cut makes the grande harder to win; a partner who cut '
        'makes it easier', () {
      double grande(List<(int, Move)> moves) => _knowledge(
        hands,
        moves: moves,
      ).winChance(Lance.grande, Random(0), samples: 400);
      final rival = grande([(0, const Mus()), (1, const NoHayMus())]);
      final partner = grande([
        (0, const Mus()),
        (1, const Mus()),
        (2, const NoHayMus()),
      ]);
      final nobody = _knowledge(
        hands,
      ).winChance(Lance.grande, Random(0), samples: 400);
      expect(rival, lessThan(nobody));
      expect(partner, greaterThan(rival));
      expect(
        _knowledge(hands, moves: [(0, const NoHayMus())]).rivalCut,
        isFalse,
      );
    });
  });

  group('what was said in the hand (#138)', () {
    const hands = {0: 'S S 5 4', 1: 'R R 6 5', 2: '4 5 6 7', 3: '1 4 6 7'};
    const rivalEnvidaGrande = <(int, Move)>[
      (0, NoHayMus()),
      (0, Paso()),
      (1, Envido(2)),
      (2, NoQuiero()),
      (0, NoQuiero()),
    ];
    const rivalPasaGrande = <(int, Move)>[
      (0, NoHayMus()),
      (0, Paso()),
      (1, Paso()),
      (2, Paso()),
      (3, Paso()),
    ];
    const chicaEnPaso = <(int, Move)>[
      (0, Paso()),
      (1, Paso()),
      (2, Paso()),
      (3, Paso()),
    ];

    test('reads the other seats\' pasos and envites of the lances played, '
        'and the pasos said before in this one, never its own moves, '
        'answers, or the envites of this lance', () {
      final knowledge = _knowledge(
        hands,
        moves: [
          ...rivalEnvidaGrande,
          (0, const Paso()),
          (1, const Paso()),
          (2, const Envido(2)),
        ],
      );
      expect(knowledge.said, {
        1: [(Lance.grande, Said.envite), (Lance.chica, Said.paso)],
        2: <(Lance, Said)>[],
        3: <(Lance, Said)>[],
      });
    });

    test('a rival who envidó at the grande makes the pares harder to win', () {
      double pares(List<(int, Move)> grande) => _knowledge(
        hands,
        moves: [...grande, ...chicaEnPaso],
      ).winChance(Lance.pares, Random(0), samples: 800);
      final envite = pares(rivalEnvidaGrande);
      final paso = pares(rivalPasaGrande);
      expect(envite, lessThan(paso - 0.1), reason: '$envite vs $paso');
    });

    test('a rival mano who passed the grande makes it easier for the seats '
        'after it', () {
      double grande(List<(int, Move)> moves) => _knowledge(
        {0: 'R C 7 5', 1: '4 5 6 7', 2: '4 5 6 7', 3: '4 5 6 7'},
        mano: 1,
        moves: moves,
      ).winChance(Lance.grande, Random(0), samples: 800);
      final before = grande([(1, const NoHayMus())]);
      final after = grande([(1, const NoHayMus()), (1, const Paso())]);
      expect(after, greaterThan(before + 0.05), reason: '$after vs $before');
    });

    test('a bluff stays possible: after an envite at the chica, a rival is '
        'still dealt, now and then, a hand that doesn\'t justify it', () {
      double unjustified(List<(int, Move)> moves) {
        final knowledge = _knowledge(hands, moves: moves);
        final random = Random(0);
        var count = 0;
        for (var i = 0; i < 2000; i++) {
          final hand = knowledge.sampleOthers(random)[1]!;
          if (lancePercentile(Lance.chica, hand)! < Knowledge.enviteAt) {
            count++;
          }
        }
        return count / 2000;
      }

      final envite = unjustified([
        ...rivalPasaGrande,
        (0, const Paso()),
        (1, const Envido(2)),
        (2, const NoQuiero()),
        (0, const NoQuiero()),
      ]);
      final nothing = unjustified([(0, const NoHayMus())]);
      expect(envite, greaterThan(0.03));
      expect(envite, lessThan(nothing * 0.6), reason: '$envite vs $nothing');
    });

    test('the percentile of a hand in a lance agrees with compareHands, '
        'is 0.5 on average, and is null for a hand that doesn\'t play it', () {
      final random = Random(0);
      final deck = [...spanishDeck];
      for (final lance in Lance.values) {
        var total = 0.0;
        var playing = 0;
        for (var i = 0; i < 4000; i++) {
          deck.shuffle(random);
          final a = deck.sublist(0, 4);
          final b = deck.sublist(4, 8);
          final va = HandValue(a, const Rules());
          final vb = HandValue(b, const Rules());
          final pa = lancePercentile(lance, a);
          final pb = lancePercentile(lance, b);
          final plays = switch (lance) {
            Lance.pares => va.hasPares,
            Lance.juego => va.hasJuego,
            Lance.punto => !va.hasJuego,
            _ => true,
          };
          expect(pa != null, plays, reason: '$lance $a');
          if (pa == null) {
            continue;
          }
          total += pa;
          playing++;
          if (pb != null) {
            expect(
              (pa - pb).sign,
              compareHands(lance, va, vb).sign.toDouble(),
              reason: '$lance $a $b',
            );
          }
        }
        expect(total / playing, closeTo(0.5, 0.02), reason: '$lance');
      }
    });
  });

  group('the tantos at stake when a pair wins a lance (#141)', () {
    Knowledge knowledge(String hand) =>
        _knowledge({0: hand, 1: '4 5 6 7', 2: '4 5 6 7', 3: '4 5 6 7'});

    test('draw the same deals as the chance of winning, so it is the same', () {
      final odds = knowledge('R R 1 1').odds(Lance.pares, Random(3));
      final chance = knowledge('R R 1 1').winChance(Lance.pares, Random(3));
      expect(odds.chance, chance);
    });

    test('nothing at grande and chica, 2 at the punto', () {
      expect(knowledge('R C 7 5').odds(Lance.grande, Random(0)).tantos, 0);
      expect(knowledge('R C 7 5').odds(Lance.chica, Random(0)).tantos, 0);
      expect(knowledge('R C 7 5').odds(Lance.punto, Random(0)).tantos, 2);
    });

    test('at pares and juego, every combination at the table in the deals '
        'this pair wins: never less than this seat\'s own', () {
      final duples = knowledge('R R 1 1').odds(Lance.pares, Random(0));
      expect(duples.tantos, greaterThanOrEqualTo(3));
      final pair = knowledge('R R 6 4').odds(Lance.pares, Random(0));
      expect(pair.tantos, lessThan(duples.tantos));
      final la31 = knowledge('R C 1 S').odds(Lance.juego, Random(0));
      expect(la31.tantos, greaterThanOrEqualTo(3));
    });
  });

  group('the partner\'s señas', () {
    const hands = {0: 'C 6 5 4', 1: '4 5 6 7', 2: 'R R 7 S', 3: '4 5 6 1'};

    test('its hand is dealt among those that make the same señas', () {
      final knowledge = _knowledge(hands);
      final random = Random(2);
      for (var i = 0; i < 200; i++) {
        final partner = HandValue(
          knowledge.sampleOthers(random)[2]!,
          const Rules(),
        );
        expect(partner.ranks.where((rank) => rank == 12), hasLength(2));
      }
    });

    test('it wins the grande more often with a partner who told dos reyes', () {
      final reading = _knowledge(
        hands,
      ).winChance(Lance.grande, Random(0), samples: 400);
      final blind = Knowledge.of(
        SeatView.of(
          MatchState(
            rules: const Rules(),
            score: const [0, 0],
            handNumber: 1,
            hand: dealt(hands),
          ),
          0,
        ),
        senas: false,
      ).winChance(Lance.grande, Random(0), samples: 400);
      expect(reading, greaterThan(blind + 0.15), reason: '$reading vs $blind');
    });
  });

  test('reading the partner\'s señas makes the estimates measurably closer '
      'to what happens, at grande and chica', () {
    for (final lance in [Lance.grande, Lance.chica]) {
      var reading = 0.0;
      var blind = 0.0;
      for (var seed = 0; seed < 300; seed++) {
        final (deck, random) = shuffledDeck(GameRandom(seed));
        final hand = HandState.deal(
          rules: const Rules(),
          mano: 0,
          deck: deck,
          random: random,
        );
        final view = SeatView.of(
          MatchState(
            rules: const Rules(),
            score: const [0, 0],
            handNumber: 2,
            hand: hand,
          ),
          0,
        );
        final won =
            bestTeam(lance, {
                  for (final seat in seats) seat: hand.valueOf(seat),
                }, 0) ==
                0
            ? 1.0
            : 0.0;
        double error(Knowledge knowledge) => pow(
          knowledge.winChance(lance, Random(seed), samples: 120) - won,
          2,
        ).toDouble();
        reading += error(Knowledge.of(view));
        blind += error(Knowledge.of(view, senas: false));
      }
      expect(
        reading,
        lessThan(blind * 0.9),
        reason: '$lance: $reading vs $blind',
      );
    }
  });

  group('valuing hands from tables', () {
    /// Seat 0's view of a hand dealt from [seed], with 4 or 8 kings, señas
    /// made by the time it is seen.
    Knowledge knowledgeOf(int seed, Rules rules) {
      final (deck, random) = shuffledDeck(GameRandom(seed));
      final hand = HandState.deal(
        rules: rules,
        mano: seed % 4,
        deck: deck,
        random: random,
      );
      return Knowledge.of(
        SeatView.of(
          MatchState(
            rules: rules,
            score: const [0, 0],
            handNumber: 2,
            hand: hand,
          ),
          0,
        ),
      );
    }

    Map<int, HandValue> table(
      Knowledge knowledge,
      Map<int, List<PlayingCard>> others,
    ) => {
      for (final MapEntry(key: seat, value: cards) in others.entries)
        seat: HandValue(cards, knowledge.rules),
      knowledge.seat: HandValue(knowledge.cards, knowledge.rules),
    };

    for (final rules in const [Rules(), Rules(kings: Kings.four)]) {
      test(
        'every lance is won as HandValue says, ${rules.kings.name} kings',
        () {
          for (var seed = 0; seed < 400; seed++) {
            final knowledge = knowledgeOf(seed, rules);
            for (final lance in Lance.values) {
              for (final partner in [true, false]) {
                final others = knowledge.sampleOthers(Random(seed));
                final values = table(knowledge, others);
                if (!partner) {
                  values.remove(knowledge.partner);
                }
                final won =
                    bestTeam(lance, values, knowledge.mano) == knowledge.team;
                expect(
                  knowledge.winChance(
                    lance,
                    Random(seed),
                    samples: 1,
                    partner: partner,
                  ),
                  won ? 1 : 0,
                  reason: 'seed $seed, $lance, partner $partner',
                );
              }
            }
          }
        },
      );

      test('en paso points are counted as enPasoPoints says, '
          '${rules.kings.name} kings', () {
        for (var seed = 0; seed < 400; seed++) {
          final knowledge = knowledgeOf(seed, rules);
          final others = knowledge.sampleOthers(Random(seed));
          final points = enPasoPoints(table(knowledge, others), knowledge.mano);
          expect(
            knowledge.advantage(Random(seed), samples: 1),
            points[knowledge.team] - points[1 - knowledge.team],
            reason: 'seed $seed',
          );
        }
      });
    }

    test('a discard is judged on the hand it draws, as HandValue says', () {
      for (var seed = 0; seed < 200; seed++) {
        final knowledge = knowledgeOf(seed, const Rules());
        final order = knowledge.drawOrders(Random(seed), 1).single;
        final cards = [for (final i in order) spanishDeck[i]];
        final keep = knowledge.cards.take(seed % 4).toList();
        final others = [
          for (final seat in seats)
            if (seat != knowledge.seat) seat,
        ];
        final points = enPasoPoints({
          for (final (i, seat) in others.indexed)
            seat: HandValue(cards.sublist(i * 4, i * 4 + 4), knowledge.rules),
          knowledge.seat: HandValue([
            ...keep,
            ...cards.skip(12).take(4 - keep.length),
          ], knowledge.rules),
        }, knowledge.mano);
        expect(
          knowledge.advantageAfterDrawing(keep, [order]),
          points[knowledge.team] - points[1 - knowledge.team],
          reason: 'seed $seed',
        );
      }
    });

    test('the deck index of every card is its place in the deck', () {
      for (final (i, card) in spanishDeck.indexed) {
        expect(deckIndex(card), i);
      }
    });
  });
}
