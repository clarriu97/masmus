// Plays bots against each other and prints a Markdown report:
//
//   dart run tool/arena.dart [a] [b] [pairs]
//
// a and b: random, heuristic or strategic (both El Calculador), or a
// heuristic personality (prudente, temeraria, calculador, farolero).
// Defaults: strategic heuristic 250. Each pair is two matches on the same
// deal with the teams swapped. The same as `tool/eval.dart arena`, which
// takes any bot and option.
import 'dart:io';

import 'eval/runner.dart';

const _bots = {
  'random': 'random',
  'heuristic': 'heuristic',
  'prudente': 'heuristic:prudente',
  'temeraria': 'heuristic:temeraria',
  'calculador': 'heuristic:calculador',
  'farolero': 'heuristic:farolero',
  'strategic': 'strategic',
};

Future<void> main(List<String> args) async {
  final a = args.isNotEmpty ? args[0] : 'strategic';
  final b = args.length > 1 ? args[1] : 'heuristic';
  final pairs = args.length > 2 ? args[2] : '250';
  if (!_bots.containsKey(a) || !_bots.containsKey(b)) {
    stderr.writeln('Bots: ${_bots.keys.join(', ')}');
    exit(64);
  }
  exitCode = await runEval(['arena', _bots[a]!, _bots[b]!, '--pairs', pairs]);
}
