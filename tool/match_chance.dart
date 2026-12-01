// Measures the chance of winning a juego from each score and refits the
// constants of matchChance (lib/bots/match_chance.dart), as Markdown:
//
//   dart run tool/match_chance.dart [target] [matches] [seed]
//
// Defaults: 40 2500 1. StrategicBot (El Calculador) in all four seats, on
// every core. Refit whenever the bots' style changes, with 20,000 matches:
// `just refit 40`. The same as `tool/eval.dart refit`.
import 'dart:io';

import 'eval/runner.dart';

Future<void> main(List<String> args) async {
  exitCode = await runEval([
    'refit',
    '--target',
    if (args.isNotEmpty) args[0] else '40',
    '--matches',
    if (args.length > 1) args[1] else '2500',
    '--seed',
    if (args.length > 2) args[2] else '1',
  ]);
}
