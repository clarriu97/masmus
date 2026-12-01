import 'dart:math';

import '../game/match.dart';
import '../game/rules.dart';
import '../game/table.dart';
import 'arena.dart';
import 'bot.dart';
import 'heuristic_bot.dart';
import 'match_chance.dart';
import 'strategic_bot.dart';

/// A score at a deal, seen from one pair: its tantos, the rivals' and
/// whether it is mano in that hand.
typedef ScoreCell = ({int us, int them, bool mano});

/// How many times a pair was dealt a hand at a [ScoreCell], and how many of
/// those juegos it went on to win.
final class Tally {
  var deals = 0;
  var wins = 0;
}

/// Who won the juego from each score at which a hand was dealt.
final class ScoreTable {
  final cells = <ScoreCell, Tally>{};
  var matches = 0;
  var hands = 0;

  void add(ScoreCell cell, {required bool won}) {
    final tally = cells.putIfAbsent(cell, Tally.new);
    tally.deals++;
    if (won) {
      tally.wins++;
    }
  }

  Map<String, Object?> toJson() => {
    'matches': matches,
    'hands': hands,
    'cells': [
      for (final MapEntry(key: cell, value: tally) in cells.entries)
        [cell.us, cell.them, if (cell.mano) 1 else 0, tally.deals, tally.wins],
    ],
  };

  static ScoreTable fromJson(Map<String, Object?> json) {
    final table = ScoreTable()
      ..matches = json['matches']! as int
      ..hands = json['hands']! as int;
    for (final cell
        in (json['cells']! as List<Object?>).cast<List<Object?>>()) {
      final [us, them, mano, deals, wins] = cell.cast<int>();
      table.cells[(us: us, them: them, mano: mano == 1)] = Tally()
        ..deals = deals
        ..wins = wins;
    }
    return table;
  }

  void addAll(ScoreTable other) {
    matches += other.matches;
    hands += other.hands;
    other.cells.forEach((cell, tally) {
      final mine = cells.putIfAbsent(cell, Tally.new);
      mine.deals += tally.deals;
      mine.wins += tally.wins;
    });
  }
}

Bot _calculador(Random random) => StrategicBot(Personality.calculador, random);

/// Plays [matches] juegos with [bot] in all four seats, seeded from [seed]
/// on, and tallies who won from every deal. The mano is the one dealt to:
/// in the first hand's mus corrido whoever cuts becomes mano (R-MUS-5), and
/// cutting already says the cards are good.
ScoreTable measureScores({
  required int matches,
  int seed = 0,
  Rules rules = const Rules(),
  BotFactory bot = _calculador,
}) {
  final table = ScoreTable();
  for (var i = 0; i < matches; i++) {
    final matchSeed = seed + i;
    final random = Random(matchSeed);
    final start = MatchState.start(seed: matchSeed, rules: rules);
    final deals = <(List<int>, int)>[];
    final winner = playMatch(
      start,
      [for (final _ in seats) bot(random)],
      onHand: (match) => deals.add((
        match.score,
        teamOf(match.handNumber == 1 ? start.hand.mano : match.hand.mano),
      )),
    );
    table
      ..matches += 1
      ..hands += deals.length;
    for (final (score, manoTeam) in deals) {
      for (final team in [0, 1]) {
        table.add((
          us: score[team],
          them: score[1 - team],
          mano: manoTeam == team,
        ), won: winner == team);
      }
    }
  }
  return table;
}

/// The constants of [matchChance] that make [table] likeliest, with their
/// standard errors. Deals of one match are correlated, so the errors are
/// somewhat optimistic.
({double a, double m, double aError, double mError}) fitMatchChance(
  ScoreTable table, {
  required int target,
}) {
  var a = 0.0;
  var m = 0.0;
  var information = (aa: 0.0, am: 0.0, mm: 0.0);
  for (var step = 0; step < 50; step++) {
    var gradientA = 0.0;
    var gradientM = 0.0;
    var aa = 0.0;
    var am = 0.0;
    var mm = 0.0;
    table.cells.forEach((cell, tally) {
      final root = sqrt(2 * target - cell.us - cell.them);
      final lead = (cell.us - cell.them) / root;
      final mano = (cell.mano ? 1 : -1) / root;
      final chance = matchChance(
        cell.us,
        cell.them,
        target,
        mano: cell.mano,
        a: a,
        m: m,
      );
      final residual = tally.wins - tally.deals * chance;
      gradientA += residual * lead;
      gradientM += residual * mano;
      final weight = tally.deals * chance * (1 - chance);
      aa += weight * lead * lead;
      am += weight * lead * mano;
      mm += weight * mano * mano;
    });
    information = (aa: aa, am: am, mm: mm);
    final determinant = aa * mm - am * am;
    final stepA = (mm * gradientA - am * gradientM) / determinant;
    final stepM = (aa * gradientM - am * gradientA) / determinant;
    a += stepA;
    m += stepM;
    if (stepA.abs() < 1e-10 && stepM.abs() < 1e-10) {
      break;
    }
  }
  final (:aa, :am, :mm) = information;
  final determinant = aa * mm - am * am;
  return (
    a: a,
    m: m,
    aError: sqrt(mm / determinant),
    mError: sqrt(aa / determinant),
  );
}

/// Deals whose predicted chance fell in one tenth of 0–1.
typedef CalibrationBin = ({
  int decile,
  int deals,
  double predicted,
  double observed,
});

/// The deals of [table] grouped by the decile of their predicted chance,
/// with the mean predicted and the observed rate of each. Empty deciles are
/// left out.
List<CalibrationBin> calibration(
  ScoreTable table, {
  required int target,
  double? a,
  double? m,
}) {
  final deals = List.filled(10, 0);
  final predicted = List.filled(10, 0.0);
  final wins = List.filled(10, 0);
  table.cells.forEach((cell, tally) {
    final chance = matchChance(
      cell.us,
      cell.them,
      target,
      mano: cell.mano,
      a: a,
      m: m,
    );
    final decile = min((chance * 10).floor(), 9);
    deals[decile] += tally.deals;
    predicted[decile] += chance * tally.deals;
    wins[decile] += tally.wins;
  });
  return [
    for (var decile = 0; decile < 10; decile++)
      if (deals[decile] > 0)
        (
          decile: decile,
          deals: deals[decile],
          predicted: predicted[decile] / deals[decile],
          observed: wins[decile] / deals[decile],
        ),
  ];
}

/// A decile of [calibration] further from what [matchChance] predicts than
/// chance allows: 3·√(2p(1−p)/n), deals of one match being correlated.
typedef DriftFailure = ({CalibrationBin bin, double tolerance});

/// The deciles with at least 50 deals where [table] drifts from the
/// constants of [matchChance] for [target].
List<DriftFailure> driftFailures(ScoreTable table, {required int target}) => [
  for (final bin in calibration(table, target: target))
    if (bin.deals >= 50)
      if (driftTolerance(bin) case final tolerance
          when (bin.observed - bin.predicted).abs() > tolerance)
        (bin: bin, tolerance: tolerance),
];

/// How far [bin] may drift by chance alone.
double driftTolerance(CalibrationBin bin) {
  final p = bin.predicted;
  return 3 * sqrt(2 * p * (1 - p) / bin.deals);
}
