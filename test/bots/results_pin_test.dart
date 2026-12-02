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
/// workers. The arena's was recorded with one random stream per seat
/// (#151), the score table's from master at 96a9318.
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
      '12 9 [0, 3, 3] | 102 117 14 67 188 33 28 0 0 | 102 119 0 35 195 63 22 1 1',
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
      '0-0p:4/1 0-0m:4/3 1-7m:1/0 2-7p:1/0 3-3p:1/1 3-3m:1/0 '
      '3-10m:1/1 4-9m:1/1 5-8p:1/0 6-17m:1/0 7-1p:1/1 7-2m:1/1 '
      '7-26p:1/0 8-5m:1/1 8-10p:1/1 8-11p:1/1 8-16p:1/1 9-4p:1/0 '
      '10-3p:1/0 10-8m:1/0 11-8m:1/0 11-14p:1/0 11-21m:1/0 12-13p:1/0 '
      '13-12m:1/1 13-17m:1/1 13-21m:1/0 13-26p:1/0 14-11m:1/1 16-8m:1/0 '
      '17-6p:1/1 17-13p:1/0 18-20m:1/0 20-18p:1/1 20-21p:1/0 21-11p:1/1 '
      '21-13p:1/1 21-20m:1/1 22-27m:1/0 24-24p:1/0 24-24m:1/1 26-7m:1/1 '
      '26-13m:1/1 27-22p:1/1',
    );
  });
}
