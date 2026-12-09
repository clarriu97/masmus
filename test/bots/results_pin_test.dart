import 'package:flutter_test/flutter_test.dart';
import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/heuristic_bot.dart';
import 'package:masmus/bots/match_chance_fit.dart';
import 'package:masmus/bots/strategic_bot.dart';
import 'package:masmus/game/rules.dart';

String _style(Style s) =>
    '${s.hands} ${s.envites} ${s.ordagos} ${s.cuts} ${s.answers} '
    '${s.quieros} ${s.bluffs} ${s.noQuieroLosses} ${s.noQuieroLossesToOrdago}';

String _arena(ArenaResult r) =>
    '${r.matches} ${r.winsA} ${r.pairs} | ${_style(r.a)} | ${_style(r.b)}';

String _scores(ScoreTable t) {
  final cells = t.cells.entries.toList()
    ..sort(
      (x, y) => x.key.us != y.key.us
          ? x.key.us - y.key.us
          : x.key.them != y.key.them
          ? x.key.them - y.key.them
          : (x.key.mano ? 1 : 0) - (y.key.mano ? 1 : 0),
    );
  return '${t.matches} ${t.hands} | '
      '${cells.map((e) => '${e.key.us}-${e.key.them}${e.key.mano ? 'm' : 'p'}:${e.value.deals}/${e.value.wins}').join(' ')}';
}

/// The same seeds give these numbers whatever runs them, and however many
/// workers. Both were recorded with #138, the arena's with one random
/// stream per seat (#151).
void main() {
  test('an arena of StrategicBot against HeuristicBot', () {
    final result = playArena(
      a: (random) => StrategicBot(Personality.calculador, random),
      b: (random) => HeuristicBot(Personality.calculador, random),
      pairs: 6,
      seed: 3,
    );
    expect(
      _arena(result),
      '12 11 [0, 1, 5] | 109 125 26 78 197 22 37 0 0 | 109 111 0 31 229 64 26 3 1',
    );
  });

  test('the scores of StrategicBot matches to 30', () {
    final table = measureScores(
      matches: 4,
      seed: 5,
      rules: const Rules(target: 30),
    );
    expect(
      _scores(table),
      '4 25 | '
      '0-0p:4/1 0-0m:4/3 1-7m:1/0 2-3p:2/1 3-2m:2/1 3-9m:1/1 '
      '4-9p:1/0 4-10p:1/1 5-8p:1/0 5-15p:1/1 5-15m:1/0 5-21p:1/0 '
      '6-17m:1/0 7-1p:1/1 7-26p:1/0 8-5m:1/1 9-3p:1/0 9-4m:1/1 '
      '9-12m:1/1 10-4m:1/0 10-17m:1/1 12-9p:1/0 13-18m:1/0 15-5p:1/1 '
      '15-5m:1/0 16-18p:1/1 17-6p:1/1 17-10p:1/0 18-13p:1/1 '
      '18-16m:1/0 18-20m:1/1 20-18p:1/0 20-24m:1/1 21-5m:1/1 '
      '21-24m:1/0 24-20p:1/0 24-21p:1/1 25-27p:1/1 26-7m:1/1 '
      '27-25m:1/0 27-29p:1/0 29-27m:1/1',
    );
  });
}
