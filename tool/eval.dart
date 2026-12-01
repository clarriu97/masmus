// Measures the bots on every core: arenas, mirror matches, the refit and
// the drift check of matchChance, or everything a bot issue measures, as a
// Markdown report. `dart run tool/eval.dart` lists the runs; `just` runs it
// compiled.
import 'dart:io';

import 'eval/runner.dart';

Future<void> main(List<String> args) async {
  exitCode = await runEval(args);
}
