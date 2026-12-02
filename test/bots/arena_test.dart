import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/bot.dart';
import 'package:masmus/bots/heuristic_bot.dart';
import 'package:masmus/bots/random_bot.dart';
import 'package:masmus/game/move.dart';

BotFactory _heuristic(Personality personality) =>
    (random) => HeuristicBot(personality, random);

/// Plays as a HeuristicBot on a stream of its own, after drawing [extra]
/// numbers from the stream the arena gave its seat: the same moves whatever
/// [extra] is.
final class _Drawing implements Bot {
  _Drawing(this.extra, this._seat);

  final int extra;
  final Random _seat;
  final _bot = HeuristicBot(Personality.prudente, Random(0));

  @override
  Move choose(SeatView view) {
    for (var i = 0; i < extra; i++) {
      _seat.nextInt(1 << 16);
    }
    return _bot.choose(view);
  }
}

final class _NeverRefuses implements Bot {
  _NeverRefuses(Random random) : _random = RandomBot(random);

  final RandomBot _random;

  @override
  Move choose(SeatView view) => view.legal.contains(MoveKind.quiero)
      ? const Quiero()
      : _random.choose(view);
}

void main() {
  group('the Wilson interval', () {
    test('matches known values', () {
      final (low, high) = wilson(50, 100);
      expect(low, closeTo(0.4038, 0.0005));
      expect(high, closeTo(0.5962, 0.0005));
    });

    test('stays inside 0–1 at the extremes', () {
      final (lowNone, highNone) = wilson(0, 10);
      expect(lowNone, 0);
      expect(highNone, closeTo(0.2775, 0.0005));
      final (lowAll, highAll) = wilson(10, 10);
      expect(lowAll, closeTo(0.7225, 0.0005));
      expect(highAll, 1);
    });
  });

  group('the interval from the pairs', () {
    test('matches known values', () {
      final (low, high) = pairInterval([1, 2, 1]);
      expect(low, closeTo(0.0999, 0.0005));
      expect(high, closeTo(0.9001, 0.0005));
    });

    test('stays inside 0–1 at the extremes', () {
      final (low, high) = pairInterval([1, 0, 3]);
      expect(low, closeTo(0.26, 0.0005));
      expect(high, 1);
    });

    test('is a point when every pair ends the same way', () {
      expect(pairInterval([0, 10, 0]), (0.5, 0.5));
      expect(pairInterval([0, 0, 5]), (1.0, 1.0));
    });

    test('says nothing with fewer than two pairs', () {
      expect(pairInterval([0, 0, 0]), (0.0, 1.0));
      expect(pairInterval([1, 0, 0]), (0.0, 1.0));
    });
  });

  test('every deal is played from both sides', () {
    final result = playArena(a: RandomBot.new, b: RandomBot.new, pairs: 20);
    expect(result.matches, 40);
    expect(result.a.hands, result.b.hands);
    expect(result.pairs.reduce((x, y) => x + y), 20);
    expect(result.winsA, result.pairs[1] + 2 * result.pairs[2]);
    expect(result.interval, pairInterval(result.pairs));
  });

  test('identical bots play both matches of a deal alike and split every '
      'pair', () {
    final result = playArena(
      a: _heuristic(Personality.calculador),
      b: _heuristic(Personality.calculador),
      pairs: 40,
    );
    expect(result.pairs, [0, 40, 0]);
    expect(result.interval, (0.5, 0.5));
    expect(result.a.toJson(), result.b.toJson());
  });

  test('each seat draws from its own stream: what one bot draws leaves the '
      'others\' moves alone', () {
    ArenaResult drawing(int extra) => playArena(
      a: (random) => _Drawing(extra, random),
      b: _heuristic(Personality.calculador),
      pairs: 20,
      seed: 7,
    );
    expect(drawing(5).toJson(), drawing(0).toJson());
  });

  test('seat streams are told apart by the match seed and the seat', () {
    final first = [
      for (final seat in [0, 1, 2, 3]) seatRandom(10, seat).nextInt(1 << 30),
    ];
    expect(first.toSet(), hasLength(4));
    expect(seatRandom(10, 2).nextInt(1 << 30), first[2]);
    expect(seatRandom(11, 2).nextInt(1 << 30), isNot(first[2]));
  });

  test('the heuristic bot clearly beats random play', () {
    final result = playArena(
      a: _heuristic(Personality.calculador),
      b: RandomBot.new,
      pairs: 250,
    );
    expect(result.interval.$1, greaterThan(0.6));
  });

  test('random bets come without the best hand about half the time, '
      'the heuristic bot bets with it more often', () {
    final result = playArena(
      a: _heuristic(Personality.calculador),
      b: RandomBot.new,
      pairs: 100,
    );
    double bluffShare(Style style) =>
        style.bluffs / (style.envites + style.ordagos);
    expect(bluffShare(result.b), inInclusiveRange(0.4, 0.6));
    expect(bluffShare(result.a), lessThan(bluffShare(result.b)));
    expect(result.a.ordagos, 0, reason: 'El Calculador never goes to órdago');
  });

  test('hands per match are the hands each team played over the matches', () {
    final result = playArena(a: RandomBot.new, b: RandomBot.new, pairs: 20);
    expect(result.a.hands, result.b.hands);
    expect(result.handsPerMatch, result.a.hands / result.matches);
    expect(result.handsPerMatch, greaterThan(1));
  });

  test('counts the matches a team lost by its own «no quiero», those to an '
      'órdago apart', () {
    final result = playArena(
      a: RandomBot.new,
      b: _heuristic(Personality.prudente),
      pairs: 100,
    );
    final b = result.b;
    expect(b.noQuieroLosses, lessThanOrEqualTo(result.winsA));
    expect(
      result.a.noQuieroLosses,
      lessThanOrEqualTo(result.matches - result.winsA),
    );
    expect(b.noQuieroLossesToOrdago, greaterThan(0));
    expect(b.noQuieroLossesToOrdago, lessThan(b.noQuieroLosses));
  });

  test('a team that never says «no quiero» never loses by one', () {
    final result = playArena(
      a: _NeverRefuses.new,
      b: RandomBot.new,
      pairs: 100,
    );
    expect(result.a.noQuieroLosses, 0);
  });
}
