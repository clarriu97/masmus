import 'dart:math';

import '../game/event.dart';
import '../game/hand_state.dart';
import '../game/hand_value.dart';
import '../game/match.dart';
import '../game/rules.dart';
import '../game/table.dart';
import 'bot.dart';

typedef BotFactory = Bot Function(Random random);

/// How a team played over the arena's matches.
final class Style {
  var hands = 0;
  var envites = 0;
  var ordagos = 0;
  var cuts = 0;

  /// Answers to the rivals' envites, and how many of them were «quiero».
  var answers = 0;
  var quieros = 0;

  /// Envites and órdagos without the best hand at the table for that lance.
  var bluffs = 0;

  /// Matches lost by a «no quiero» of this team that took the rivals to the
  /// target, and how many of those refused an órdago.
  var noQuieroLosses = 0;
  var noQuieroLossesToOrdago = 0;

  double perHand(int count) => hands == 0 ? 0 : count / hands;

  double get acceptShare => answers == 0 ? 0 : quieros / answers;

  List<int> get _counts => [
    hands,
    envites,
    ordagos,
    cuts,
    answers,
    quieros,
    bluffs,
    noQuieroLosses,
    noQuieroLossesToOrdago,
  ];

  void _set(List<int> counts) {
    hands = counts[0];
    envites = counts[1];
    ordagos = counts[2];
    cuts = counts[3];
    answers = counts[4];
    quieros = counts[5];
    bluffs = counts[6];
    noQuieroLosses = counts[7];
    noQuieroLossesToOrdago = counts[8];
  }

  /// Adds [other]'s counts to these.
  void add(Style other) => _set([
    for (final (i, count) in _counts.indexed) count + other._counts[i],
  ]);

  List<int> toJson() => _counts;

  static Style fromJson(List<Object?> json) => Style().._set(json.cast<int>());
}

final class ArenaResult {
  ArenaResult({
    required this.matches,
    required this.winsA,
    required this.a,
    required this.b,
    required this.pairs,
  });

  final int matches;
  final int winsA;
  final Style a;
  final Style b;

  /// How many deals A won in neither of their two matches, in one, in both.
  final List<int> pairs;

  double get winRateA => winsA / matches;

  double get handsPerMatch => a.hands / matches;

  /// 95 % interval of [winRateA] from the pairs (see [pairInterval]).
  (double, double) get interval => pairInterval(pairs);

  /// The results of consecutive seed ranges as one.
  static ArenaResult merged(Iterable<ArenaResult> results) {
    final a = Style();
    final b = Style();
    var matches = 0;
    var winsA = 0;
    final pairs = [0, 0, 0];
    for (final result in results) {
      matches += result.matches;
      winsA += result.winsA;
      a.add(result.a);
      b.add(result.b);
      for (final (won, count) in result.pairs.indexed) {
        pairs[won] += count;
      }
    }
    return ArenaResult(
      matches: matches,
      winsA: winsA,
      a: a,
      b: b,
      pairs: pairs,
    );
  }

  Map<String, Object?> toJson() => {
    'matches': matches,
    'winsA': winsA,
    'a': a.toJson(),
    'b': b.toJson(),
    'pairs': pairs,
  };

  static ArenaResult fromJson(Map<String, Object?> json) => ArenaResult(
    matches: json['matches']! as int,
    winsA: json['winsA']! as int,
    a: Style.fromJson(json['a']! as List<Object?>),
    b: Style.fromJson(json['b']! as List<Object?>),
    pairs: (json['pairs']! as List<Object?>).cast<int>(),
  );
}

/// The 95 % Wilson score interval for [wins] out of [total].
(double, double) wilson(int wins, int total) {
  const z = 1.96;
  final p = wins / total;
  final denominator = 1 + z * z / total;
  final center = (p + z * z / (2 * total)) / denominator;
  final margin =
      z * sqrt(p * (1 - p) / total + z * z / (4 * total * total)) / denominator;
  return (max(0, center - margin), min(1, center + margin));
}

/// The 95 % normal interval of the share of matches won, from [pairs]: how
/// many pairs of duplicate matches were won in neither match, in one, in
/// both. Each pair scores 0, ½ or 1, and the interval is their mean ± 1.96
/// standard errors, clamped to 0–1: the two matches of a deal are not
/// independent, so this is the honest width, narrower than Wilson's on
/// matches when the pair cancels luck out. A point when every pair ends the
/// same way; 0–1 with fewer than two pairs.
(double, double) pairInterval(List<int> pairs) {
  final [none, one, both] = pairs;
  final n = none + one + both;
  if (n < 2) {
    return (0, 1);
  }
  final mean = (one / 2 + both) / n;
  final squares =
      none * mean * mean +
      one * (0.5 - mean) * (0.5 - mean) +
      both * (1 - mean) * (1 - mean);
  final margin = 1.96 * sqrt(squares / (n - 1) / n);
  return (max(0, mean - margin), min(1, mean + margin));
}

/// The random stream of the bot at [seat] in the match of [matchSeed]: its
/// own, so what one bot draws never changes what another one gets.
Random seatRandom(int matchSeed, int seat) => Random(matchSeed * 4 + seat);

/// Plays [pairs] × 2 matches between team A (bots from [a]) and team B
/// ([b]). Each seed is played twice with the same deal and the teams swapped
/// between seats 0/2 and 1/3, so the luck of the cards cancels out. The bot
/// in a seat draws from that seat's stream in both matches, so the luck of
/// the bots cancels out too: bots that decide alike play both matches of a
/// deal as the same game, and only the decisions that differ decide a pair.
ArenaResult playArena({
  required BotFactory a,
  required BotFactory b,
  required int pairs,
  int seed = 0,
  Rules rules = const Rules(),
}) {
  var winsA = 0;
  final outcomes = [0, 0, 0];
  final styleA = Style();
  final styleB = Style();
  for (var i = 0; i < pairs; i++) {
    var won = 0;
    for (final aSeatsEven in [true, false]) {
      final matchSeed = seed + i;
      final aTeam = aSeatsEven ? 0 : 1;
      final bots = [
        for (final seat in seats)
          (teamOf(seat) == aTeam ? a : b)(seatRandom(matchSeed, seat)),
      ];
      final winner = playMatch(
        MatchState.start(seed: matchSeed, rules: rules),
        bots,
        onHand: (match) {
          for (final team in [0, 1]) {
            _record(team == aTeam ? styleA : styleB, match.hand, team);
          }
          if (match.end == MatchEnd.noQuiero) {
            final loser = 1 - match.winner!;
            _recordNoQuieroLoss(loser == aTeam ? styleA : styleB, match.hand);
          }
        },
      );
      if (winner == aTeam) {
        won++;
      }
    }
    winsA += won;
    outcomes[won]++;
  }
  return ArenaResult(
    matches: pairs * 2,
    winsA: winsA,
    a: styleA,
    b: styleB,
    pairs: outcomes,
  );
}

/// Plays [start] to the end of its juego with [bots] in their seats and
/// returns the winning team. [onHand] sees the match as each hand ends,
/// still holding the score at its deal.
int playMatch(
  MatchState start,
  List<Bot> bots, {
  required void Function(MatchState match) onHand,
}) {
  var match = start;
  while (true) {
    if (match.isOver) {
      onHand(match);
      return match.winner!;
    }
    if (match.isCounted) {
      onHand(match);
      match = match.nextHand();
      continue;
    }
    final seat = match.hand.turn!;
    match = match.play(seat, bots[seat].choose(SeatView.of(match, seat)));
  }
}

void _recordNoQuieroLoss(Style style, HandState hand) {
  style.noQuieroLosses++;
  final refused = hand.log.lastWhere(
    (event) => event is EnvidoSaid || event is OrdagoSaid,
  );
  if (refused is OrdagoSaid) {
    style.noQuieroLossesToOrdago++;
  }
}

void _record(Style style, HandState hand, int team) {
  style.hands++;
  Lance? lance;
  for (final event in hand.log) {
    switch (event) {
      case LanceStarted(lance: final started):
        lance = started;
      case NoHayMusSaid(:final seat) when teamOf(seat) == team:
        style.cuts++;
      case QuieroSaid(:final seat) when teamOf(seat) == team:
        style.answers++;
        style.quieros++;
      case NoQuieroSaid(:final seat) when teamOf(seat) == team:
        style.answers++;
      case EnvidoSaid(:final seat) when teamOf(seat) == team:
        style.envites++;
        if (!_hasBest(hand, lance!, team)) {
          style.bluffs++;
        }
      case OrdagoSaid(:final seat) when teamOf(seat) == team:
        style.ordagos++;
        if (!_hasBest(hand, lance!, team)) {
          style.bluffs++;
        }
      default:
        break;
    }
  }
}

/// Whether [team] holds the best hand at the table for [lance], ties going
/// to whoever speaks first (R-LAN-7).
bool _hasBest(HandState hand, Lance lance, int team) {
  int? best;
  for (final seat in speakingOrder(hand.mano)) {
    final value = hand.valueOf(seat);
    final plays = switch (lance) {
      Lance.pares => value.hasPares,
      Lance.juego => value.hasJuego,
      _ => true,
    };
    if (plays &&
        (best == null || compareHands(lance, value, hand.valueOf(best)) > 0)) {
      best = seat;
    }
  }
  return best != null && teamOf(best) == team;
}
