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
/// workers. Both were recorded with #141, the arena's with one random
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
      '12 10 [0, 2, 4] | 98 123 19 68 171 20 40 0 0 | 98 100 0 30 217 61 21 2 0',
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
      '4 26 | '
      '0-0p:4/1 0-0m:4/3 1-7m:1/0 2-3p:2/1 3-2m:2/1 3-9m:1/1 '
      '3-10m:1/1 4-10p:1/1 5-8p:1/0 5-16p:1/1 6-17m:1/0 '
      '7-1p:1/1 7-26p:1/0 8-5m:1/1 9-3p:1/0 9-10p:1/1 9-12m:1/1 '
      '10-3p:1/0 10-4m:1/0 10-9m:1/0 10-15p:1/0 10-18m:1/1 '
      '10-20m:1/0 12-9p:1/0 13-17m:1/0 13-24p:1/0 15-10m:1/1 '
      '15-19p:1/1 16-5m:1/0 16-22p:1/0 17-6p:1/1 17-13p:1/1 '
      '17-28m:1/0 18-10p:1/0 19-15m:1/0 19-25m:1/1 20-10p:1/1 '
      '22-16m:1/1 24-13m:1/1 24-28p:1/1 25-19p:1/0 26-7m:1/1 '
      '28-17p:1/1 28-24m:1/0',
    );
  });
}
