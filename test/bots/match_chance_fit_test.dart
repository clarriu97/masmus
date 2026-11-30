import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/bot.dart';
import 'package:masmus/bots/heuristic_bot.dart';
import 'package:masmus/bots/match_chance.dart';
import 'package:masmus/bots/match_chance_fit.dart';
import 'package:masmus/game/match.dart';
import 'package:masmus/game/rules.dart';
import 'package:masmus/game/table.dart';

/// Every cell short of 40, each dealt [deals] times and won as the model
/// with [a] and [m] says.
ScoreTable _drawn({required double a, required double m, int deals = 20}) {
  final random = Random(7);
  final table = ScoreTable();
  for (var us = 0; us < 40; us++) {
    for (var them = 0; them < 40; them++) {
      for (final mano in [true, false]) {
        final chance = matchChance(us, them, 40, mano: mano, a: a, m: m);
        for (var i = 0; i < deals; i++) {
          table.add((
            us: us,
            them: them,
            mano: mano,
          ), won: random.nextDouble() < chance);
        }
      }
    }
  }
  return table;
}

void main() {
  group('fitting', () {
    for (final (a, m) in [(0.6, 0.2), (0.755, 0.116)]) {
      test('recovers a = $a and m = $m from a table drawn from them', () {
        final fit = fitMatchChance(_drawn(a: a, m: m, deals: 200), target: 40);
        expect(fit.aError, inExclusiveRange(0, 0.01));
        expect(fit.mError, inExclusiveRange(0.01, 0.03));
        expect(fit.a, closeTo(a, 3 * fit.aError));
        expect(fit.m, closeTo(m, 3 * fit.mError));
      });
    }

    test('fits to a target of 30 too', () {
      final random = Random(3);
      final table = ScoreTable();
      for (var us = 0; us < 30; us++) {
        for (var them = 0; them < 30; them++) {
          for (final mano in [true, false]) {
            final chance = matchChance(us, them, 30, mano: mano, a: 0.9, m: 0);
            for (var i = 0; i < 30; i++) {
              table.add((
                us: us,
                them: them,
                mano: mano,
              ), won: random.nextDouble() < chance);
            }
          }
        }
      }
      final fit = fitMatchChance(table, target: 30);
      expect(fit.a, closeTo(0.9, 3 * fit.aError));
      expect(fit.m, closeTo(0, 3 * fit.mError));
    });
  });

  test('calibration groups deals by decile of the predicted chance', () {
    final table = ScoreTable()
      ..add((us: 0, them: 0, mano: true), won: true)
      ..add((us: 0, them: 0, mano: true), won: false)
      ..add((us: 0, them: 0, mano: false), won: false)
      ..add((us: 35, them: 25, mano: true), won: true);
    final bins = calibration(table, target: 40);
    final manoChance = matchChance(0, 0, 40, mano: true);
    final postreChance = matchChance(0, 0, 40, mano: false);
    final leadChance = matchChance(35, 25, 40, mano: true);
    expect(bins.map((bin) => bin.decile), [4, 5, 8]);
    expect(bins.map((bin) => bin.deals), [1, 2, 1]);
    expect(bins[0].predicted, closeTo(postreChance, 1e-12));
    expect(bins[0].observed, 0);
    expect(bins[1].predicted, closeTo(manoChance, 1e-12));
    expect(bins[1].observed, 0.5);
    expect(bins[2].predicted, closeTo(leadChance, 1e-12));
    expect(bins.last.observed, 1);
  });

  group('measuring', () {
    final table = measureScores(matches: 6, seed: 11);

    test('counts every deal once for each pair', () {
      var deals = 0;
      var wins = 0;
      var mirroredDeals = 0;
      table.cells.forEach((cell, tally) {
        deals += tally.deals;
        wins += tally.wins;
        final mirror =
            table.cells[(us: cell.them, them: cell.us, mano: !cell.mano)];
        mirroredDeals += mirror?.deals ?? 0;
        expect(tally.wins + (mirror?.wins ?? 0), tally.deals);
      });
      expect(table.matches, 6);
      expect(deals, 2 * table.hands);
      expect(mirroredDeals, deals);
      expect(wins, table.hands);
      expect(table.hands, greaterThanOrEqualTo(6));
    });

    test('starts every match at 0–0', () {
      final opening =
          (table.cells[(us: 0, them: 0, mano: true)]?.deals ?? 0) +
          (table.cells[(us: 0, them: 0, mano: false)]?.deals ?? 0);
      expect(opening, greaterThanOrEqualTo(2 * 6));
    });

    test('takes the mano of the deal, not the one mus corrido moved to', () {
      Bot heuristic(Random random) =>
          HeuristicBot(Personality.calculador, random);
      var moved = 0;
      for (var seed = 0; seed < 20; seed++) {
        final start = MatchState.start(seed: seed);
        final random = Random(seed);
        var firstMano = start.hand.mano;
        final winner = playMatch(
          start,
          [for (final _ in seats) heuristic(random)],
          onHand: (match) {
            if (match.handNumber == 1) {
              firstMano = match.hand.mano;
            }
          },
        );
        if (teamOf(firstMano) != teamOf(start.hand.mano)) {
          moved++;
        }
        final table = measureScores(matches: 1, seed: seed, bot: heuristic);
        final manoTeam = teamOf(start.hand.mano);
        expect(
          table.cells[(us: 0, them: 0, mano: true)]!.wins,
          winner == manoTeam ? 1 : 0,
          reason: 'seed $seed',
        );
      }
      expect(moved, greaterThan(0));
    });

    test('plays the same matches for the same seed', () {
      final again = measureScores(matches: 6, seed: 11);
      expect(again.hands, table.hands);
      expect(again.cells.length, table.cells.length);
      table.cells.forEach((cell, tally) {
        expect(again.cells[cell]?.deals, tally.deals);
        expect(again.cells[cell]?.wins, tally.wins);
      });
    });

    test('plays to the rules it is given', () {
      final thirty = measureScores(
        matches: 2,
        seed: 1,
        rules: const Rules(target: 30),
        bot: (random) => HeuristicBot(Personality.calculador, random),
      );
      expect(thirty.matches, 2);
      for (final cell in thirty.cells.keys) {
        expect(cell.us, lessThan(30));
        expect(cell.them, lessThan(30));
      }
    });

    test('adds up tables', () {
      final sum = ScoreTable()
        ..addAll(table)
        ..addAll(table);
      expect(sum.matches, 12);
      expect(sum.hands, 2 * table.hands);
      table.cells.forEach((cell, tally) {
        expect(sum.cells[cell]!.deals, 2 * tally.deals);
      });
    });
  });

  /// More matches locally: `MATCH_CHANCE_MATCHES=20000 flutter test
  /// test/bots/match_chance_fit_test.dart`. The tolerance shrinks with them.
  for (final target in [30, 40]) {
    test('the shipped constants still fit the bots to $target', () {
      final matches =
          int.tryParse(Platform.environment['MATCH_CHANCE_MATCHES'] ?? '') ??
          200;
      final table = measureScores(
        matches: matches,
        seed: 100001,
        rules: Rules(target: target),
      );
      for (final bin in calibration(table, target: target)) {
        if (bin.deals < 50) {
          continue;
        }
        final p = bin.predicted;
        final tolerance = 3 * sqrt(2 * p * (1 - p) / bin.deals);
        expect(
          bin.observed,
          closeTo(p, tolerance),
          reason: 'decile ${bin.decile}, ${bin.deals} deals',
        );
      }
    }, timeout: const Timeout(Duration(minutes: 30)));
  }
}
