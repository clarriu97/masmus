// Measures the chance of winning a juego from each score and refits the
// constants of matchChance (lib/bots/match_chance.dart), as Markdown:
//
//   dart run tool/match_chance.dart [target] [matches] [seed]
//
// Defaults: 40 2500 1. StrategicBot (El Calculador) in all four seats; the
// matches are split across one isolate per processor. Refit whenever the
// bots' style changes, with 20,000 matches.
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:masmus/bots/match_chance.dart';
import 'package:masmus/bots/match_chance_fit.dart';
import 'package:masmus/game/rules.dart';

Future<void> main(List<String> args) async {
  final target = args.isNotEmpty ? int.parse(args[0]) : 40;
  final matches = args.length > 1 ? int.parse(args[1]) : 2500;
  final seed = args.length > 2 ? int.parse(args[2]) : 1;
  if (target != 30 && target != 40) {
    stderr.writeln('The target is 30 or 40.');
    exit(64);
  }
  final rules = Rules(target: target);
  final workers = min(Platform.numberOfProcessors, matches);
  final chunks = await Future.wait([
    for (var worker = 0; worker < workers; worker++)
      Isolate.run(() {
        final from = matches * worker ~/ workers;
        final to = matches * (worker + 1) ~/ workers;
        return measureScores(
          matches: to - from,
          seed: seed + from,
          rules: rules,
        );
      }),
  ]);
  final table = ScoreTable();
  for (final chunk in chunks) {
    table.addAll(chunk);
  }
  final fit = fitMatchChance(table, target: target);

  String three(double value) => value.toStringAsFixed(3);
  String interval(double value, double error) =>
      '${three(value)} (95 %: ${three(value - 1.96 * error)}–'
      '${three(value + 1.96 * error)})';
  String cell(int us, int them, {required bool mano}) {
    final tally = table.cells[(us: us, them: them, mano: mano)];
    final observed = tally == null || tally.deals == 0
        ? '—'
        : '${three(tally.wins / tally.deals)} (n = ${tally.deals})';
    return '| $us–$them ${mano ? 'mano' : 'postre'} | '
        '${three(matchChance(us, them, target, mano: mano))} | '
        '${three(matchChance(us, them, target, mano: mano, a: fit.a, m: fit.m))}'
        ' | $observed |';
  }

  String shown(double? value) => value == null ? '—' : three(value);
  final shipped = {
    for (final bin in calibration(table, target: target)) bin.decile: bin,
  };
  final fitted = {
    for (final bin in calibration(table, target: target, a: fit.a, m: fit.m))
      bin.decile: bin,
  };
  stdout.writeln('''
### The chance of winning a juego to $target

${table.matches} matches (seeds $seed–${seed + matches - 1}), ${table.hands} hands, ${(table.hands / table.matches).toStringAsFixed(2)} hands per match.

| | In the code | Fitted |
|---|---|---|
| a | ${matchChanceConstants[target]!.a} | ${interval(fit.a, fit.aError)} |
| m | ${matchChanceConstants[target]!.m} | ${interval(fit.m, fit.mError)} |

Calibration by decile of the predicted chance (deals of one match are
correlated, so the intervals are somewhat optimistic):

| Decile | Deals (code) | Predicted | Observed | Deals (fitted) | Predicted | Observed |
|---|---|---|---|---|---|---|
${[for (var decile = 0; decile < 10; decile++)
    if (shipped[decile] != null || fitted[decile] != null) '| $decile | ${shipped[decile]?.deals ?? '—'} | ${shown(shipped[decile]?.predicted)} | ${shown(shipped[decile]?.observed)} | ${fitted[decile]?.deals ?? '—'} | ${shown(fitted[decile]?.predicted)} | ${shown(fitted[decile]?.observed)} |'].join('\n')}

| Score | Code | Fitted | Observed |
|---|---|---|---|
${[
    for (final (us, them) in [(0, 0), (target - 5, target - 15), (target - 5, target - 10), (target - 3, target - 3)])
      for (final mano in [true, false]) cell(us, them, mano: mano),
  ].join('\n')}''');
}
