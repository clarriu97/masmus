import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/bot.dart';
import 'package:masmus/bots/heuristic_bot.dart';
import 'package:masmus/bots/match_chance.dart';
import 'package:masmus/bots/random_bot.dart';
import 'package:masmus/bots/strategic_bot.dart';
import 'package:masmus/game/cards.dart';
import 'package:masmus/game/deck.dart';
import 'package:masmus/game/event.dart';
import 'package:masmus/game/game_random.dart';
import 'package:masmus/game/hand_state.dart';
import 'package:masmus/game/hand_value.dart';
import 'package:masmus/game/match.dart';
import 'package:masmus/game/move.dart';
import 'package:masmus/game/rules.dart';
import 'package:masmus/game/table.dart';

import '../game/helpers.dart';
import '../game/scenario.dart';

const _seeds = [0, 1, 2, 3, 4];

const _filler = {1: '4 5 6 7', 2: '4 5 6 7', 3: '4 5 6 7'};

MatchState _match(
  Map<int, String> hands, {
  int mano = 0,
  List<int> score = const [0, 0],
  Rules rules = const Rules(),
}) => MatchState(
  rules: rules,
  score: score,
  handNumber: 1,
  hand: dealt(hands, mano: mano, rules: rules),
);

MatchState _playAll(MatchState match, List<(int, Move)> moves) {
  var current = match;
  for (final (seat, move) in moves) {
    current = current.play(seat, move);
  }
  return current;
}

List<Move> _choices(MatchState match, int seat) => [
  for (final seed in _seeds)
    StrategicBot(
      Personality.calculador,
      Random(seed),
    ).choose(SeatView.of(match, seat)),
];

bool _playing(MatchState match, Lance lance) => switch (match.hand.phase) {
  LanceTurn(lance: final playing) => playing == lance,
  _ => false,
};

int _mostEnvitesByATeam(List<GameEvent> log) {
  final start = log.lastIndexWhere((event) => event is LanceStarted);
  final seats = [
    for (final event in log.skip(start + 1))
      if (event case EnvidoSaid(:final seat)) seat,
  ];
  return [
    for (final team in [0, 1])
      seats.where((seat) => teamOf(seat) == team).length,
  ].reduce(max);
}

void main() {
  group('mus', () {
    test('cuts it with 31, duples of kings or medias of kings', () {
      for (final hand in ['R C 7 4', 'R R C C', 'R R R 5']) {
        expect(
          _choices(_match({0: hand, ..._filler}), 0),
          everyElement(isA<NoHayMus>()),
          reason: hand,
        );
      }
    });

    test('asks for mus with a hand that wins nothing', () {
      final match = _playAll(
        _match({0: '4 5 6 7', 1: '4 5 6 7', 2: 'S C 2 2', 3: 'S C 3 3'}),
        [(0, const Mus())],
      );
      expect(_choices(match, 1), everyElement(isA<Mus>()));
    });

    test('decides on its own cards: a partner who told duples, medias or 31 '
        'stays strong through the mus, so a hand with nothing asks for it', () {
      for (final partner in ['R R C C', 'R R R 7', 'R C S 1']) {
        final match = _match({
          0: '4 5 6 7',
          1: '4 5 6 7',
          2: partner,
          3: '4 5 6 7',
        });
        expect(match.legalMoves(0), contains(MoveKind.mus));
        expect(SeatView.of(match, 0).partnerSenas, isNotEmpty);
        expect(_choices(match, 0), everyElement(isA<Mus>()), reason: partner);
      }
    });
  });

  group('discards', () {
    MatchState discarding(String hand) =>
        _playAll(_match({0: hand, ..._filler}), [
          for (final seat in [0, 1, 2, 3]) (seat, const Mus()),
        ]);

    List<List<PlayingCard>> discards(String hand) => [
      for (final move in _choices(discarding(hand), 0)) (move as Discard).cards,
    ];

    test('keep a pair of kings', () {
      for (final thrown in discards('R R 6 4')) {
        expect(thrown, isNot(contains(PlayingCard.parse('Ro'))));
        expect(thrown, isNot(contains(PlayingCard.parse('Rc'))));
      }
    });

    test('throw away only the odd card of medias of kings', () {
      expect(discards('R R R 5'), everyElement(cards('5o')));
    });

    test('keep three figures to look for juego', () {
      for (final thrown in discards('C S S 4')) {
        expect(thrown, cards('4o'));
      }
    });

    test('keep a pair of aces', () {
      for (final thrown in discards('1 1 6 7')) {
        expect(thrown, isNot(contains(PlayingCard.parse('1o'))));
        expect(thrown, isNot(contains(PlayingCard.parse('1c'))));
      }
    });
  });

  group('envites', () {
    MatchState grande(
      String hand, {
      int mano = 1,
      List<int> score = const [0, 0],
    }) => _playAll(_match({0: hand, ..._filler}, mano: mano, score: score), [
      (mano, const NoHayMus()),
    ]);

    test('never refuses with four kings at grande', () {
      final match = _playAll(grande('R R R R'), [(1, const Envido(2))]);
      expect(_choices(match, 0), everyElement(isNot(isA<NoQuiero>())));
    });

    test('never goes to órdago at grande with four aces', () {
      final match = _playAll(grande('1 1 1 1', mano: 0), []);
      expect(_choices(match, 0), everyElement(isNot(isA<Ordago>())));
    });

    test('an órdago is accepted more readily when far behind', () {
      MatchState ordago(List<int> score) =>
          _playAll(grande('R C 7 5', score: score), [(1, const Ordago())]);
      expect(_choices(ordago(const [5, 35]), 0), everyElement(isA<Quiero>()));
      expect(_choices(ordago(const [35, 5]), 0), everyElement(isA<NoQuiero>()));
      const thirty = Rules(target: 30);
      MatchState ordagoTo30(List<int> score) => _playAll(
        _match(
          {0: 'R C 7 5', ..._filler},
          mano: 1,
          score: score,
          rules: thirty,
        ),
        [(1, const NoHayMus()), (1, const Ordago())],
      );
      expect(
        _choices(ordagoTo30(const [5, 25]), 0),
        everyElement(isA<Quiero>()),
      );
      expect(
        _choices(ordagoTo30(const [25, 5]), 0),
        everyElement(isA<NoQuiero>()),
      );
    });

    group('an órdago against the chance of winning the match by refusing', () {
      MatchState lastToAnswer(String hand, List<int> score, Rules rules) =>
          _playAll(
            _match({0: hand, ..._filler}, mano: 1, score: score, rules: rules),
            [(1, const NoHayMus()), (1, const Ordago()), (2, const NoQuiero())],
          );
      MatchState firstToAnswer(String hand, List<int> score, Rules rules) =>
          _playAll(
            _match({0: hand, ..._filler}, mano: 3, score: score, rules: rules),
            [(3, const NoHayMus()), (3, const Ordago())],
          );
      const forty = Rules();
      const thirty = Rules(target: 30);

      test('refusing is worth the chance of the next hand, where the mano '
          'passes to the other pair', () {
        for (final (rules, scores) in [
          (
            forty,
            const [
              [35, 30],
              [30, 35],
              [0, 0],
            ],
          ),
          (
            thirty,
            const [
              [25, 20],
            ],
          ),
        ]) {
          for (final score in scores) {
            final asPostre = SeatView.of(
              lastToAnswer('R R R 7', score, rules),
              0,
            );
            final asMano = SeatView.of(
              _playAll(
                _match({0: 'R R R 7', ..._filler}, score: score, rules: rules),
                [(0, const NoHayMus()), (0, const Paso()), (1, const Ordago())],
              ),
              0,
            );
            final [us, them] = score;
            final target = rules.target;
            expect(
              StrategicBot.nextHandChance(asPostre, give: 1),
              matchChance(us, them + 1, target, mano: true),
              reason: '$score to $target, postre now',
            );
            expect(
              StrategicBot.nextHandChance(asMano, give: 1),
              matchChance(us, them + 1, target, mano: false),
              reason: '$score to $target, mano now',
            );
            expect(
              StrategicBot.nextHandChance(asPostre, give: 1),
              greaterThan(StrategicBot.nextHandChance(asMano, give: 1)),
            );
          }
        }
      });

      test(
        'the leader near the end refuses the hand the trailing pair accepts with',
        () {
          expect(
            _choices(lastToAnswer('R C 7 5', const [38, 20], forty), 0),
            everyElement(isA<NoQuiero>()),
          );
          expect(
            _choices(lastToAnswer('R C 7 5', const [28, 10], thirty), 0),
            everyElement(isA<NoQuiero>()),
          );
        },
      );

      test('an órdago over a raise pays what was accepted if refused', () {
        MatchState overARaise(List<int> score) => _playAll(
          _match({0: '4 5 6 7', ..._filler}, mano: 1, score: score),
          [
            (1, const NoHayMus()),
            (1, const Envido(2)),
            (2, const Envido(2)),
            (3, const Ordago()),
          ],
        );
        expect(
          _choices(overARaise(const [36, 36]), 0),
          everyElement(isA<Quiero>()),
          reason: 'refusing gives 4 and the match',
        );
        expect(
          _choices(overARaise(const [36, 35]), 0),
          everyElement(isA<NoQuiero>()),
          reason: 'refusing gives 4 and leaves them at 39',
        );
      });

      test('never refuses when refusing hands the rivals the match', () {
        for (final (rules, score) in [
          (forty, const [38, 39]),
          (thirty, const [28, 29]),
        ]) {
          expect(
            _choices(lastToAnswer('4 5 6 7', score, rules), 0),
            everyElement(isA<Quiero>()),
            reason: '$score, last to answer',
          );
          expect(
            _choices(firstToAnswer('4 5 6 7', score, rules), 0),
            everyElement(isA<Quiero>()),
            reason: '$score, partner still to answer',
          );
        }
      });
    });

    test('without señas, lets the partner decide when its own hand is not '
        'good', () {
      final match = _playAll(
        _match({
          0: '4 5 6 7',
          1: '6 5 4 1',
          2: 'R R R 7',
          3: 'C C 6 5',
        }, mano: 1),
        [(1, const NoHayMus()), (1, const Envido(2))],
      );
      expect(match.hand.turn, 2);
      expect(_choices(match, 2), everyElement(isNot(isA<NoQuiero>())));
      final weak = _playAll(
        _match(
          {0: 'R R R 7', 1: '6 5 4 1', 2: '4 5 6 7', 3: 'C C 6 5'},
          mano: 1,
          rules: const Rules(senas: false),
        ),
        [(1, const NoHayMus()), (1, const Envido(2))],
      );
      expect(weak.hand.turn, 2);
      expect(_choices(weak, 2), everyElement(isA<NoQuiero>()));
    });

    test('with señas, a weak hand whose partner told medias de reyes plays '
        'the grande for the pair', () {
      final match = _playAll(
        _match({
          0: 'R R R 7',
          1: '6 5 4 1',
          2: '4 5 6 7',
          3: 'C C 6 5',
        }, mano: 1),
        [(1, const NoHayMus()), (1, const Envido(2))],
      );
      expect(match.hand.turn, 2);
      expect(_choices(match, 2), everyElement(isNot(isA<NoQuiero>())));
    });
  });

  test('a pair that bet with nothing and was raised never pays to see: '
      'it refuses, or a bluffer raises again (seen in a playtest)', () {
    for (final personality in Personality.values) {
      for (final seed in [..._seeds, 5, 6, 7, 8, 9]) {
        var match = _playAll(
          _match({
            0: 'R R 7 7',
            1: '4 5 6 7',
            2: 'R R C 7',
            3: '4 5 6 1',
          }, mano: 1),
          [(1, const NoHayMus()), (1, const Envido(2)), (2, const Envido(2))],
        );
        for (var answers = 0; answers < 2; answers++) {
          final seat = match.hand.turn!;
          if (!_playing(match, Lance.grande) || seat.isEven) {
            break;
          }
          final move = StrategicBot(
            personality,
            Random(seed),
          ).choose(SeatView.of(match, seat));
          expect(
            move,
            isNot(isA<Quiero>()),
            reason: '$personality, seed $seed, seat $seat',
          );
          if (move is! NoQuiero) {
            break;
          }
          match = match.play(seat, move);
        }
      }
    }
  });

  test('two strong hands at grande raise at most once each, not without end '
      '(a playtest reached 40 in the first hand)', () {
    for (final seed in _seeds) {
      var match = _match({
        0: 'R R 3 7',
        1: '3 3 R 6',
        2: 'R 3 C 7',
        3: 'C C 6 5',
      }, mano: 1);
      final bots = [
        for (final personality in Personality.values)
          StrategicBot(personality, Random(seed)),
      ];
      match = match.play(1, const NoHayMus());
      while (_playing(match, Lance.grande)) {
        final seat = match.hand.turn!;
        match = match.play(seat, bots[seat].choose(SeatView.of(match, seat)));
      }
      final envites = match.hand.log.whereType<EnvidoSaid>().toList();
      for (final team in [0, 1]) {
        expect(
          envites.where((envite) => teamOf(envite.seat) == team).length,
          lessThanOrEqualTo(StrategicBot.maxEnvites),
          reason: 'seed $seed: $envites',
        );
      }
    }
  });

  test('against rivals who cut the mus, the careful bluff far less and the '
      'bluffers about the same', () {
    int bluffs(Personality personality, {required bool rivalCut}) {
      final match = _playAll(
        _match({
          0: '4 5 6 7',
          1: 'S C 6 5',
          2: '4 5 6 1',
          3: 'R R C 1',
        }, rules: const Rules(senas: false)),
        [
          if (rivalCut) ...[
            (0, const Mus()),
            (1, const NoHayMus()),
          ] else
            (0, const NoHayMus()),
        ],
      );
      expect(match.hand.turn, 0);
      var count = 0;
      for (var seed = 0; seed < 400; seed++) {
        final move = StrategicBot(
          personality,
          Random(seed),
        ).choose(SeatView.of(match, 0));
        if (move is Envido) {
          count++;
        }
      }
      return count;
    }

    final careful = bluffs(Personality.calculador, rivalCut: true);
    final carefulFree = bluffs(Personality.calculador, rivalCut: false);
    expect(
      careful,
      lessThan(carefulFree * 0.7),
      reason: '$careful vs $carefulFree',
    );
    final bluffer = bluffs(Personality.farolero, rivalCut: true);
    final blufferFree = bluffs(Personality.farolero, rivalCut: false);
    expect(
      bluffer,
      greaterThan(blufferFree * 0.8),
      reason: '$bluffer vs $blufferFree',
    );
  });

  group('bluffs by position: every paso said before in the lance makes a '
      'bluff likelier, up to a cap', () {
    int opens(Personality personality, MatchState match) {
      expect(match.hand.turn, 0);
      var count = 0;
      for (var seed = 0; seed < 400; seed++) {
        final move = StrategicBot(
          personality,
          Random(seed),
        ).choose(SeatView.of(match, 0));
        if (move is Envido) {
          count++;
        }
      }
      return count;
    }

    int bluffs(Personality personality, {required int pasosBefore}) {
      final mano = (4 - pasosBefore) % 4;
      final match = _playAll(
        _match(
          {0: '4 5 6 7', 1: 'S C 6 5', 2: '4 5 6 1', 3: 'R R C 1'},
          mano: mano,
          rules: const Rules(senas: false),
        ),
        [
          if (mano == 0) ...[
            (0, const Mus()),
            (1, const NoHayMus()),
          ] else
            (mano, const NoHayMus()),
          for (var i = 0; i < pasosBefore; i++) ((mano + i) % 4, const Paso()),
        ],
      );
      expect(SeatView.of(match, 0).lance, Lance.grande);
      return opens(personality, match);
    }

    MatchState lastAtPares({required int mano}) {
      final order = [for (var i = 0; i < 4; i++) (mano + i) % 4];
      final match = _playAll(
        _match(
          {0: '4 4 5 6', 1: 'S S 6 5', 2: '1 5 6 7', 3: 'R R C 1'},
          mano: mano,
          rules: const Rules(senas: false),
        ),
        [
          if (mano == 0) ...[
            (0, const Mus()),
            (1, const NoHayMus()),
          ] else
            (mano, const NoHayMus()),
          for (var lance = 0; lance < 2; lance++)
            for (final seat in order) (seat, const Paso()),
          for (final seat in order.takeWhile((seat) => seat != 0))
            if (seat != 2) (seat, const Paso()),
        ],
      );
      expect(SeatView.of(match, 0).lance, Lance.pares);
      return match;
    }

    test('the postre after three pasos bluffs at least twice as often as the '
        'mano with everyone to speak', () {
      final mano = bluffs(Personality.calculador, pasosBefore: 0);
      final postre = bluffs(Personality.calculador, pasosBefore: 3);
      expect(
        postre,
        greaterThanOrEqualTo(mano * 2),
        reason: '$postre vs $mano',
      );
    });

    test('every paso before counts: at the pares, with a pair of fours '
        'against two rivals with pares, a bot bluffs more after one paso '
        'than first, and more after two', () {
      int at(int mano) =>
          opens(Personality.calculador, lastAtPares(mano: mano));
      final first = at(0);
      final second = at(3);
      final last = at(1);
      expect(second, greaterThan(first), reason: '$second vs $first');
      expect(last, greaterThan(second), reason: '$last vs $second');
    });

    test('the cap: El Farolero, last at the pares after two pasos, with a '
        'pair of fours against two rivals with pares, bluffs about '
        '${StrategicBot.bluffCap} of the time, not every time', () {
      final match = lastAtPares(mano: 1);
      final farolero = opens(Personality.farolero, match);
      expect(farolero, inInclusiveRange(100, 180));
    });

    test('the personalities keep their order after three pasos', () {
      final prudente = bluffs(Personality.prudente, pasosBefore: 3);
      final calculador = bluffs(Personality.calculador, pasosBefore: 3);
      final temeraria = bluffs(Personality.temeraria, pasosBefore: 3);
      final farolero = bluffs(Personality.farolero, pasosBefore: 3);
      expect(prudente, lessThan(calculador));
      expect(calculador, lessThan(temeraria));
      expect(temeraria, lessThanOrEqualTo(farolero));
    });
  });

  test('when the partner refused, a bot answers with its own hand alone: '
      'nobody accepts an envite at the punto with 18 or less (a playtest '
      'saw a 17 accept one)', () {
    var answered = 0;
    for (var seed = 0; seed < 700; seed++) {
      final (deck, random) = shuffledDeck(GameRandom(seed));
      var match = MatchState(
        rules: const Rules(),
        score: const [0, 0],
        handNumber: 2,
        hand: HandState.deal(
          rules: const Rules(),
          mano: 0,
          deck: deck,
          random: random,
        ),
      );
      if (seats.any((seat) => match.hand.valueOf(seat).hasJuego)) {
        continue;
      }
      match = match.play(0, const NoHayMus());
      while (!_playing(match, Lance.punto)) {
        match = match.play(match.hand.turn!, const Paso());
      }
      match = _playAll(match, [(0, const Envido(4)), (1, const NoQuiero())]);
      final seat = match.hand.turn;
      if (seat != 3 || match.hand.valueOf(3).points > 18) {
        continue;
      }
      for (final personality in Personality.values) {
        answered++;
        expect(
          StrategicBot(personality, Random(seed)).choose(SeatView.of(match, 3)),
          isNot(isA<Quiero>()),
          reason: '$personality, seed $seed',
        );
      }
    }
    expect(answered, greaterThan(40));
  });

  group('playing as a pair', () {
    int accepts(MatchState match, int seat) => [
      for (final personality in Personality.values)
        for (final seed in _seeds)
          StrategicBot(
            personality,
            Random(seed),
          ).choose(SeatView.of(match, seat)),
    ].whereType<Quiero>().length;

    test('with the partner still to answer, a middling hand leaves it the '
        'decision; answering last, the same hand takes it more often', () {
      const hands = {0: '4 5 6 1', 1: 'C C 6 5', 2: 'R C 7 6', 3: 'S 7 4 1'};
      final first = _playAll(
        _match(hands, mano: 1, rules: const Rules(senas: false)),
        [(1, const NoHayMus()), (1, const Envido(2))],
      );
      expect(first.hand.turn, 2, reason: 'before you');
      final last = _playAll(
        _match(hands, mano: 3, rules: const Rules(senas: false)),
        [(3, const NoHayMus()), (3, const Envido(2)), (0, const NoQuiero())],
      );
      expect(last.hand.turn, 2, reason: 'after you refused');
      expect(accepts(first, 2), lessThan(accepts(last, 2)));
    });

    test('a partner\'s envite is a sign of strength: raised over it, the '
        'same hand accepts more often, unless its señas already told', () {
      const hands = {0: '4 5 6 1', 1: 'C C 6 5', 2: 'R C 7 6', 3: 'S 7 4 1'};
      MatchState raised({required bool partnerBet, bool senas = false}) =>
          _playAll(_match(hands, mano: 2, rules: Rules(senas: senas)), [
            (2, const NoHayMus()),
            (2, const Paso()),
            (3, const Paso()),
            if (partnerBet) ...[
              (0, const Envido(2)),
              (1, const Envido(2)),
            ] else ...[
              (0, const Paso()),
              (1, const Envido(2)),
            ],
          ]);
      final withPartner = raised(partnerBet: true);
      final alone = raised(partnerBet: false);
      expect(withPartner.hand.turn, 2);
      expect(alone.hand.turn, 2);
      expect(accepts(withPartner, 2), greaterThan(accepts(alone, 2)));
      final told = raised(partnerBet: true, senas: true);
      expect(SeatView.of(told, 2).partnerSenas, isNotNull);
      expect(
        accepts(told, 2),
        accepts(raised(partnerBet: false, senas: true), 2),
        reason: 'its señas already told what it holds',
      );
    });
  });

  group('a «no quiero» that ends the match (#129)', () {
    List<Move> choices(SeatView Function() view) => [
      for (final personality in Personality.values)
        for (final seed in _seeds)
          StrategicBot(personality, Random(seed)).choose(view()),
    ];
    List<Move> everyone(MatchState match, int seat) =>
        choices(() => SeatView.of(match, seat));

    const passGrandeAndChica = [
      (1, Paso()),
      (2, Paso()),
      (3, Paso()),
      (0, Paso()),
      (1, Paso()),
      (2, Paso()),
      (3, Paso()),
      (0, Paso()),
    ];

    MatchState pares(List<int> score, {int target = 40}) {
      final match = _playAll(
        _match(
          {0: '4 4 5 6', 1: 'R R 6 7', 2: '4 5 6 7', 3: '4 5 6 7'},
          mano: 1,
          score: score,
          rules: Rules(target: target),
        ),
        [(1, const NoHayMus()), ...passGrandeAndChica, (1, const Envido(2))],
      );
      expect(_playing(match, Lance.pares), isTrue);
      expect(match.hand.turn, 0);
      return match;
    }

    test('answering last, never refuses when refusing gives the rivals the '
        'match', () {
      expect(
        everyone(pares(const [38, 39]), 0),
        everyElement(isNot(isA<NoQuiero>())),
      );
    });

    test('with its partner still to answer, it doesn\'t leave it the '
        'decision', () {
      final match = _playAll(
        _match(
          {0: '4 4 5 6', 1: '4 5 6 7', 2: '5 5 6 7', 3: 'R R 6 7'},
          mano: 1,
          score: const [38, 39],
        ),
        [
          (1, const NoHayMus()),
          ...passGrandeAndChica,
          (2, const Paso()),
          (3, const Envido(2)),
        ],
      );
      expect(match.hand.turn, 0);
      expect(match.hand.phase, isA<LanceTurn>());
      expect((match.hand.phase as LanceTurn).envite!.responders, [0, 2]);
      expect(everyone(match, 0), everyElement(isNot(isA<NoQuiero>())));
    });

    test('with a target of 30 too', () {
      expect(
        everyone(pares(const [28, 29], target: 30), 0),
        everyElement(isNot(isA<NoQuiero>())),
      );
    });

    test('refusing a raise pays what was accepted: two tantos short, never '
        'refuses it', () {
      final match = _playAll(
        _match(
          {0: '4 5 6 7', 1: 'R R R 7', 2: '4 5 6 7', 3: '4 5 6 7'},
          score: const [30, 38],
        ),
        [
          (0, const NoHayMus()),
          (0, const Envido(2)),
          (1, const Envido(2)),
          (2, const NoQuiero()),
        ],
      );
      expect(match.hand.turn, 0);
      expect(SeatView.of(match, 0).envite!.noQuieroPoints, 2);
      expect(everyone(match, 0), everyElement(isNot(isA<NoQuiero>())));
    });

    test('one tanto short of the target is not the target: answers as '
        'today', () {
      expect(everyone(pares(const [30, 38]), 0), contains(isA<NoQuiero>()));
    });

    MatchState chica(
      List<int> score, {
      int mano = 0,
      int seat = 0,
      int target = 40,
    }) {
      final match = _playAll(
        _match(
          {
            0: '4 5 6 7',
            1: '4 5 6 7',
            2: '4 5 6 7',
            3: '4 5 6 7',
            seat: 'R R C S',
          },
          mano: mano,
          score: score,
          rules: Rules(target: target),
        ),
        [
          (mano, const NoHayMus()),
          for (var i = 0; i < 4; i++) ((mano + i) % 4, const Paso()),
          for (var i = 0; i < 4 && (mano + i) % 4 != seat; i++)
            ((mano + i) % 4, const Paso()),
        ],
      );
      expect(_playing(match, Lance.chica), isTrue);
      expect(match.hand.turn, seat);
      expect(match.hand.phase, isA<LanceTurn>());
      expect((match.hand.phase as LanceTurn).envite, isNull);
      return match;
    }

    test('one tanto short, opens with an envite whatever its hand: the '
        'rivals\' «no quiero» would take it out', () {
      expect(
        everyone(chica(const [39, 38]), 0),
        everyElement(isA<Envido>().having((e) => e.amount, 'amount', 2)),
      );
    });

    test('with a target of 30 too', () {
      expect(
        everyone(chica(const [29, 28], target: 30), 0),
        everyElement(isA<Envido>().having((e) => e.amount, 'amount', 2)),
      );
    });

    test('also after the rivals passed', () {
      expect(
        everyone(chica(const [39, 38], mano: 1), 0),
        everyElement(isA<Envido>().having((e) => e.amount, 'amount', 2)),
      );
    });

    test('from either seat of the pair', () {
      expect(
        everyone(chica(const [39, 38], mano: 2, seat: 2), 2),
        everyElement(isA<Envido>().having((e) => e.amount, 'amount', 2)),
      );
    });

    test('a hand worth an órdago still throws it before the envite', () {
      final match = _playAll(
        _match({0: 'R R R R', ..._filler}, score: const [39, 38]),
        [(0, const NoHayMus())],
      );
      expect(_playing(match, Lance.grande), isTrue);
      expect(everyone(match, 0), contains(isA<Ordago>()));
    });

    test('two tantos short, opens as today', () {
      expect(everyone(chica(const [38, 38]), 0), contains(isA<Paso>()));
    });

    test('advising its partner, never advises refusing', () {
      expect(
        choices(() => SeatView.advising(pares(const [38, 39]), 2)),
        everyElement(isNot(isA<NoQuiero>())),
      );
    });
  });

  group('the leader keeps off the órdago (#132)', () {
    test('the leader needs a lance read of at least today\'s bar, and more '
        'the surer it is of the juego', () {
      expect(StrategicBot.leaderOrdagoBar(0.7, 0.5), closeTo(0.875, 1e-9));
      expect(StrategicBot.leaderOrdagoBar(0.85, 0.5), closeTo(0.90, 1e-9));
      expect(StrategicBot.leaderOrdagoBar(0.85, 0.2), closeTo(0.93, 1e-9));
      expect(StrategicBot.leaderOrdagoBar(0.85, 0.9), closeTo(0.86, 1e-9));
      expect(StrategicBot.leaderOrdagoBar(0.95, 0.5), closeTo(1.0, 1e-9));
    });

    test('the bar never drops below today\'s, rises with the chance of the '
        'juego and falls with boldness', () {
      for (var w = 0.70; w <= 1.0; w += 0.01) {
        for (final personality in Personality.values) {
          final b = personality.boldness;
          final bar = StrategicBot.leaderOrdagoBar(w, b);
          expect(bar, greaterThanOrEqualTo(0.95 - 0.15 * b));
          expect(
            StrategicBot.leaderOrdagoBar(w + 0.01, b),
            greaterThanOrEqualTo(bar),
          );
          expect(
            StrategicBot.leaderOrdagoBar(w, b + 0.1),
            lessThanOrEqualTo(bar),
          );
        }
      }
    });

    bool opens(int us, int them, double chance, {bool nextMano = true}) =>
        StrategicBot.opensWithOrdago(
          chance: chance,
          us: us,
          them: them,
          target: 40,
          nextMano: nextMano,
          boldness: Personality.calculador.boldness,
        );

    test('below a chance of 0.7 of the juego, today\'s rule', () {
      for (final nextMano in [true, false]) {
        expect(opens(30, 26, 0.88, nextMano: nextMano), isTrue);
        expect(opens(30, 26, 0.86, nextMano: nextMano), isFalse);
        expect(opens(25, 35, 0.88, nextMano: nextMano), isTrue);
        expect(opens(15, 38, 0.88, nextMano: nextMano), isTrue);
        expect(opens(15, 38, 0.6, nextMano: nextMano), isTrue);
        expect(opens(20, 20, 1.0, nextMano: nextMano), isFalse);
      }
    });

    test('from a chance of 0.7 of the juego, the leader\'s bar', () {
      for (final nextMano in [true, false]) {
        final bar = StrategicBot.leaderOrdagoBar(
          matchChance(35, 25, 40, mano: nextMano),
          Personality.calculador.boldness,
        );
        expect(bar, greaterThan(0.875));
        expect(opens(35, 25, bar - 0.005, nextMano: nextMano), isFalse);
        expect(opens(35, 25, bar + 0.005, nextMano: nextMano), isTrue);
        expect(opens(32, 25, 0.88, nextMano: nextMano), isTrue);
        expect(opens(38, 15, 1.0, nextMano: nextMano), isFalse);
      }
    });

    test('a leader with its own score short of the end never opens with an '
        'órdago', () {
      expect(opens(29, 10, 1.0), isFalse);
    });

    MatchState opening(String hand, List<int> score, {int target = 40}) =>
        _playAll(
          _match(
            {0: hand, ..._filler},
            mano: 1,
            score: score,
            rules: Rules(target: target),
          ),
          [
            (1, const NoHayMus()),
            (1, const Paso()),
            (2, const Paso()),
            (3, const Paso()),
          ],
        );

    for (final (target, ahead, behind) in [
      (40, const [38, 15], const [15, 38]),
      (30, const [28, 5], const [5, 28]),
    ]) {
      test('to $target, R R C S at grande: no órdago at $ahead, órdago at '
          '$behind', () {
        expect(
          _choices(opening('R R C S', ahead, target: target), 0),
          everyElement(isNot(isA<Ordago>())),
        );
        expect(
          _choices(opening('R R C S', behind, target: target), 0),
          everyElement(isA<Ordago>()),
        );
      });
    }
  });

  group('the trailing pair órdagos in desperation (#133)', () {
    test('a pair in desperation needs a lance read a little above its '
        'chance of the juego, the bold less', () {
      expect(StrategicBot.trailingOrdagoBar(0.1, 0.5), closeTo(0.225, 1e-9));
      expect(StrategicBot.trailingOrdagoBar(0.1, 0.2), closeTo(0.27, 1e-9));
      expect(StrategicBot.trailingOrdagoBar(0.1, 0.9), closeTo(0.165, 1e-9));
      for (var w = 0.0; w < StrategicBot.trailingAt; w += 0.01) {
        for (final personality in Personality.values) {
          final b = personality.boldness;
          final bar = StrategicBot.trailingOrdagoBar(w, b);
          expect(
            StrategicBot.trailingOrdagoBar(w + 0.01, b),
            greaterThanOrEqualTo(bar),
          );
          expect(
            StrategicBot.trailingOrdagoBar(w, b + 0.1),
            lessThanOrEqualTo(bar),
          );
        }
      }
    });

    bool opens(int us, int them, double chance, {bool nextMano = true}) =>
        StrategicBot.opensWithOrdago(
          chance: chance,
          us: us,
          them: them,
          target: 40,
          nextMano: nextMano,
          boldness: Personality.calculador.boldness,
        );

    test('with the rivals within 10 of the target, the bar of '
        'desperation', () {
      for (final nextMano in [true, false]) {
        final juego = matchChance(30, 35, 40, mano: nextMano);
        expect(juego, lessThan(StrategicBot.trailingAt));
        final bar = StrategicBot.trailingOrdagoBar(
          juego,
          Personality.calculador.boldness,
        );
        expect(opens(30, 35, bar - 0.005, nextMano: nextMano), isFalse);
        expect(opens(30, 35, bar + 0.005, nextMano: nextMano), isTrue);
        expect(opens(15, 35, 0.5, nextMano: nextMano), isTrue);
      }
    });

    test('with the rivals further from the target, no desperation', () {
      for (final nextMano in [true, false]) {
        expect(opens(25, 29, 0.8, nextMano: nextMano), isFalse);
        expect(opens(0, 25, 0.8, nextMano: nextMano), isFalse);
        expect(opens(0, 29, 0.85, nextMano: nextMano), isFalse);
      }
    });

    test('level near the end, only a strong lance', () {
      expect(opens(30, 30, 0.8), isFalse);
      expect(opens(30, 30, 0.88), isTrue);
    });

    MatchState opening(String hand, List<int> score, {int target = 40}) =>
        _playAll(
          _match(
            {0: hand, ..._filler},
            mano: 1,
            score: score,
            rules: Rules(target: target),
          ),
          [
            (1, const NoHayMus()),
            (1, const Paso()),
            (2, const Paso()),
            (3, const Paso()),
          ],
        );

    for (final (target, desperate, level, early) in [
      (40, const [15, 35], const [30, 30], const [0, 25]),
      (30, const [5, 25], const [20, 20], const [0, 15]),
    ]) {
      test('to $target, R S 6 4 at grande: órdago at $desperate, none at '
          '$level or $early', () {
        expect(
          _choices(opening('R S 6 4', desperate, target: target), 0),
          everyElement(isA<Ordago>()),
        );
        for (final score in [level, early]) {
          expect(
            _choices(opening('R S 6 4', score, target: target), 0),
            everyElement(isNot(isA<Ordago>())),
            reason: '$score',
          );
        }
      });
    }
  });

  group('a rival\'s envite says its hand is good (#157)', () {
    MatchState lastToAnswer(String hand) => _playAll(
      _match({0: hand, ..._filler}, mano: 1),
      [(1, const NoHayMus()), (1, const Envido(2)), (2, const NoQuiero())],
    );

    test('a king and a horse with small cards don\'t pay to see an envite '
        'at grande', () {
      expect(
        _choices(lastToAnswer('R C 5 4'), 0),
        everyElement(isA<NoQuiero>()),
      );
    });

    test('a king, a horse and a seven still do', () {
      expect(_choices(lastToAnswer('R C 7 5'), 0), everyElement(isA<Quiero>()));
    });
  });

  group('the size of an envite says how good the hand is (#141)', () {
    MatchState lastToAnswer(String hand, int envite) => _playAll(
      _match({0: hand, ..._filler}, mano: 1),
      [(1, const NoHayMus()), (1, Envido(envite)), (2, const NoQuiero())],
    );

    test('two kings and two aces pay to see an envite of 2 at grande, not '
        'one of 10', () {
      expect(
        _choices(lastToAnswer('R R 1 1', 2), 0),
        everyElement(isA<Quiero>()),
      );
      expect(
        _choices(lastToAnswer('R R 1 1', 10), 0),
        everyElement(isA<NoQuiero>()),
      );
    });

    test('each rival envite costs betSignal, more the bigger it is', () {
      expect(StrategicBot.envitedSignal(2), StrategicBot.betSignal);
      expect(StrategicBot.envitedSignal(4), closeTo(0.30, 1e-9));
      expect(StrategicBot.envitedSignal(10), closeTo(0.379, 0.001));
    });

    test('the break-even counts the combinations at stake', () {
      expect(StrategicBot.breakEven(stake: 2, noQuiero: 1, tantos: 0), 0.25);
      expect(
        StrategicBot.breakEven(stake: 10, noQuiero: 1, tantos: 2),
        closeTo(9 / 22, 1e-9),
      );
    });
  });

  group('an envite of 5 now and then, with a strong hand or a bluff '
      '(#141)', () {
    MatchState passTo(MatchState start, Lance lance) {
      var match = start;
      while (!_playing(match, lance)) {
        final seat = match.hand.turn!;
        final move = match.legalMoves(seat).contains(MoveKind.mus)
            ? const NoHayMus()
            : const Paso();
        match = match.play(seat, move);
      }
      return match;
    }

    List<int> amounts(
      MatchState match,
      int seat, {
      Personality personality = Personality.calculador,
    }) => [
      for (var seed = 0; seed < 400; seed++)
        if (StrategicBot(
              personality,
              Random(seed),
            ).choose(SeatView.of(match, seat))
            case Envido(:final amount))
          amount,
    ];

    test('with 31 as mano at the juego, at 0–0, sometimes envida more than 2: '
        '5, never anything else', () {
      final match = passTo(
        _match({
          0: 'R C S 1',
          1: 'R R S 3',
          2: '4 5 6 7',
          3: '4 5 6 7',
        }, rules: const Rules(senas: false)),
        Lance.juego,
      );
      expect(match.hand.turn, 0);
      final said = amounts(match, 0);
      expect(said.length, greaterThan(300), reason: 'it envida with 31');
      expect(said.toSet(), {2, 5});
      final fives = said.where((amount) => amount == 5).length;
      expect(fives / said.length, inInclusiveRange(0.05, 0.2));
    });

    test('a bluff is sized the same way: some of them are 5', () {
      final match = _playAll(
        _match(
          {0: '4 5 6 7', 1: 'S C 6 5', 2: '4 5 6 1', 3: 'R R C 1'},
          mano: 1,
          rules: const Rules(senas: false),
        ),
        [
          (1, const NoHayMus()),
          (1, const Paso()),
          (2, const Paso()),
          (3, const Paso()),
        ],
      );
      final said = amounts(match, 0, personality: Personality.farolero);
      expect(said.length, greaterThan(50), reason: 'it bluffs');
      final fives = said.where((amount) => amount == 5).length;
      expect(fives / said.length, inInclusiveRange(0.03, 0.25));
    });

    test('a middling hand that envida says 2', () {
      final match = passTo(
        _match({0: 'R C 7 5', ..._filler}, rules: const Rules(senas: false)),
        Lance.grande,
      );
      final said = amounts(match, 0);
      expect(said, isNotEmpty);
      expect(said, everyElement(2));
    });

    test(
      'one tanto short of the target, the envite is 2 whatever the hand',
      () {
        final match = passTo(
          _match(
            {0: 'R R R 1', ..._filler},
            score: const [39, 20],
            rules: const Rules(senas: false),
          ),
          Lance.grande,
        );
        expect(amounts(match, 0), everyElement(2));
      },
    );

    test('a raise is always 2', () {
      final match = _playAll(_match({0: 'R R R R', ..._filler}, mano: 1), [
        (1, const NoHayMus()),
        (1, const Envido(2)),
        (2, const NoQuiero()),
      ]);
      expect(amounts(match, 0), everyElement(2));
    });
  });

  group('the pasos before say the hand is good (#138)', () {
    MatchState postreAfterThreePasos(String hand) =>
        _playAll(_match({0: hand, ..._filler}, mano: 1), [
          (1, const NoHayMus()),
          (1, const Paso()),
          (2, const Paso()),
          (3, const Paso()),
        ]);

    test('after three pasos at the grande, the postre opens with a king and '
        'a horse', () {
      expect(
        _choices(postreAfterThreePasos('R C 6 4'), 0),
        everyElement(isA<Envido>()),
      );
    });

    test('a king with small cards still passes', () {
      expect(
        _choices(postreAfterThreePasos('R 7 6 5'), 0),
        everyElement(isA<Paso>()),
      );
    });
  });

  group('a credible órdago says what the thrower holds (#135)', () {
    MatchState lastToAnswer(String hand, List<int> score, {int target = 40}) =>
        _playAll(
          _match(
            {0: hand, ..._filler},
            mano: 1,
            score: score,
            rules: Rules(target: target),
          ),
          [(1, const NoHayMus()), (1, const Ordago()), (2, const NoQuiero())],
        );

    test('a pair is in desperation below a chance of the juego of 0.3, with '
        'the rivals within 10 of the target', () {
      bool desperate(int us, int them, {int target = 40}) => [
        for (final nextMano in [true, false])
          StrategicBot.inDesperation(
            us: us,
            them: them,
            target: target,
            nextMano: nextMano,
          ),
      ].every((it) => it);
      expect(desperate(15, 35), isTrue);
      expect(desperate(30, 30), isFalse);
      expect(desperate(0, 25), isFalse);
      expect(desperate(5, 25, target: 30), isTrue);
      expect(desperate(20, 20, target: 30), isFalse);
      expect(desperate(0, 15, target: 30), isFalse);
      for (final nextMano in [true, false]) {
        for (var us = 0; us < 40; us++) {
          for (var them = 0; them < 40; them++) {
            expect(
              StrategicBot.inDesperation(
                us: us,
                them: them,
                target: 40,
                nextMano: nextMano,
              ),
              matchChance(us, them, 40, mano: nextMano) <
                      StrategicBot.trailingAt &&
                  them >= 30,
              reason: '$us–$them',
            );
          }
        }
      }
    });

    test('at level scores, a hand read a little above what refusing leaves '
        'refuses: the órdago says the thrower holds more', () {
      expect(
        _choices(lastToAnswer('R C 7 5', const [0, 0]), 0),
        everyElement(isA<NoQuiero>()),
      );
      expect(
        _choices(lastToAnswer('R R 7 5', const [30, 25]), 0),
        everyElement(isA<NoQuiero>()),
      );
    });

    test('a strong hand still accepts it', () {
      expect(
        _choices(lastToAnswer('R R R 5', const [0, 0]), 0),
        everyElement(isA<Quiero>()),
      );
      expect(
        _choices(lastToAnswer('R R R R', const [30, 25]), 0),
        everyElement(isA<Quiero>()),
      );
    });

    test('an órdago in desperation is answered on the read alone', () {
      for (final (score, target) in [
        (const [35, 15], 40),
        (const [25, 5], 30),
      ]) {
        expect(
          _choices(lastToAnswer('R R R 5', score, target: target), 0),
          everyElement(isA<Quiero>()),
          reason: '$score to $target',
        );
      }
    });

    test('a refusal that hands the rivals the match is never said', () {
      expect(
        _choices(lastToAnswer('4 5 6 7', const [10, 39]), 0),
        everyElement(isA<Quiero>()),
      );
    });
  });

  test('plays whole matches with only legal moves', () {
    for (var seed = 0; seed < 12; seed++) {
      final bots = [
        for (final personality in Personality.values)
          StrategicBot(personality, Random(seed)),
      ];
      var match = MatchState.start(seed: seed);
      var moves = 0;
      while (!match.isOver) {
        if (match.isCounted) {
          match = match.nextHand();
          continue;
        }
        final seat = match.hand.turn!;
        final move = bots[seat].choose(SeatView.of(match, seat));
        expect(match.isLegal(seat, move), isTrue, reason: 'seed $seed: $move');
        match = match.play(seat, move);
        expect(
          _mostEnvitesByATeam(match.hand.log),
          lessThanOrEqualTo(StrategicBot.maxEnvites),
          reason: 'seed $seed',
        );
        expect(++moves, lessThan(5000), reason: 'seed $seed never ends');
      }
    }
  });

  test('beats the heuristic bot in the arena', () {
    final result = playArena(
      a: (random) => StrategicBot(Personality.calculador, random),
      b: (random) => HeuristicBot(Personality.calculador, random),
      pairs: 150,
    );
    expect(result.interval.$1, greaterThan(0.5));
  });

  test('each personality has its own measurable style, and all of them '
      'still play with sense', () {
    final styles = {
      for (final personality in Personality.values)
        personality: playArena(
          a: (random) => StrategicBot(personality, random),
          b: (random) => StrategicBot(Personality.calculador, random),
          pairs: 30,
        ),
    };
    double envites(Personality p) => styles[p]!.a.perHand(styles[p]!.a.envites);
    double bluffs(Personality p) =>
        styles[p]!.a.bluffs / (styles[p]!.a.envites + styles[p]!.a.ordagos);
    double accepts(Personality p) => styles[p]!.a.acceptShare;
    double cuts(Personality p) => styles[p]!.a.perHand(styles[p]!.a.cuts);
    const prudente = Personality.prudente;
    const calculador = Personality.calculador;
    const temeraria = Personality.temeraria;
    const farolero = Personality.farolero;

    expect(envites(prudente), lessThan(envites(calculador)));
    expect(envites(calculador), lessThan(envites(farolero)));
    expect(bluffs(farolero), greaterThan(bluffs(temeraria)));
    expect(bluffs(prudente), lessThan(bluffs(calculador)));
    expect(accepts(temeraria), greaterThan(accepts(calculador)));
    expect(accepts(prudente), lessThan(accepts(calculador)));
    expect(cuts(temeraria), greaterThan(cuts(prudente)));
    for (final personality in Personality.values) {
      final (low, _) = playArena(
        a: (random) => StrategicBot(personality, random),
        b: RandomBot.new,
        pairs: 30,
      ).interval;
      expect(low, greaterThan(0.5), reason: '$personality beats random');
    }
  });
}
