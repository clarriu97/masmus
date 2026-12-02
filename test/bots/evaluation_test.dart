import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/evaluation.dart';
import 'package:masmus/bots/heuristic_bot.dart';
import 'package:masmus/bots/match_chance_fit.dart';
import 'package:masmus/bots/strategic_bot.dart';
import 'package:masmus/game/rules.dart';

String _arena(ArenaResult result) => jsonEncode(result.toJson());

String _scores(ScoreTable table) {
  final cells =
      (table.toJson()['cells']! as List<Object?>).map(jsonEncode).toList()
        ..sort();
  return '${table.matches} ${table.hands} $cells';
}

Future<ArenaResult> _arenaInChunks({
  required int pairs,
  required int seed,
  required int workers,
  required int chunk,
}) async => ArenaResult.merged(
  await inChunks(
    count: pairs,
    workers: workers,
    chunk: chunk,
    run: (from, to) => playArena(
      a: (random) => StrategicBot(Personality.calculador, random),
      b: (random) => HeuristicBot(Personality.calculador, random),
      pairs: to - from,
      seed: seed + from,
    ),
  ),
);

void main() {
  group('chunks', () {
    test('cover every item once, in order', () {
      expect(chunksOf(25), [(0, 10), (10, 20), (20, 25)]);
      expect(chunksOf(10), [(0, 10)]);
      expect(chunksOf(3, size: 1), [(0, 1), (1, 2), (2, 3)]);
    });

    test('of nothing are none', () {
      expect(chunksOf(0), isEmpty);
    });
  });

  group('in parallel', () {
    test('results come back in the order of the ranges', () async {
      for (final workers in [1, 3, 10]) {
        final results = await inChunks(
          count: 23,
          chunk: 4,
          workers: workers,
          run: (from, to) => [for (var i = from; i < to; i++) i * i],
        );
        expect(results.expand((chunk) => chunk), [
          for (var i = 0; i < 23; i++) i * i,
        ]);
      }
    });

    test('progress counts items, up to all of them', () async {
      final seen = <int>[];
      await inChunks(
        count: 25,
        workers: 2,
        run: (from, to) => to - from,
        onProgress: seen.add,
      );
      expect(seen, hasLength(3));
      expect(seen.last, 25);
    });

    test('progress may hold what can\'t be sent to an isolate', () async {
      final sink = StreamController<int>();
      final seen = <int>[];
      sink.stream.listen(seen.add);
      await inChunks(
        count: 4,
        chunk: 2,
        run: (from, to) => to,
        onProgress: sink.add,
      );
      await sink.close();
      expect(seen, [2, 4]);
    });

    test('each result is handed over as it comes, by its range', () async {
      final seen = <int, int>{};
      await inChunks(
        count: 9,
        chunk: 3,
        workers: 2,
        run: (from, to) => from * 10,
        onResult: (index, result) => seen[index] = result,
      );
      expect(seen, {0: 0, 1: 30, 2: 60});
    });

    test('needs a worker at least', () {
      expect(
        () => inChunks(count: 3, workers: 0, run: (from, to) => from),
        throwsArgumentError,
      );
    });

    test('nothing to run gives nothing', () async {
      expect(await inChunks(count: 0, run: (from, to) => from), isEmpty);
    });

    test('a failure in a worker reaches the caller', () async {
      await expectLater(
        inChunks(
          count: 5,
          chunk: 1,
          run: (from, to) => from == 3 ? throw StateError('seed $from') : from,
        ),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('the same numbers for any number of workers', () {
    test('an arena', () async {
      final single = _arena(
        playArena(
          a: (random) => StrategicBot(Personality.calculador, random),
          b: (random) => HeuristicBot(Personality.calculador, random),
          pairs: 6,
          seed: 3,
        ),
      );
      for (final (workers, chunk) in [(1, 6), (3, 1), (10, 4)]) {
        expect(
          _arena(
            await _arenaInChunks(
              pairs: 6,
              seed: 3,
              workers: workers,
              chunk: chunk,
            ),
          ),
          single,
          reason: '$workers workers, chunks of $chunk',
        );
      }
    });

    test('the scores of a refit', () async {
      const rules = Rules(target: 30);
      final single = _scores(measureScores(matches: 4, seed: 5, rules: rules));
      for (final (workers, chunk) in [(1, 4), (3, 1), (10, 3)]) {
        final table = ScoreTable();
        for (final chunkTable in await inChunks(
          count: 4,
          workers: workers,
          chunk: chunk,
          run: (from, to) =>
              measureScores(matches: to - from, seed: 5 + from, rules: rules),
        )) {
          table.addAll(chunkTable);
        }
        expect(_scores(table), single, reason: '$workers workers');
      }
    });
  });

  group('JSON', () {
    test('an arena result survives it', () {
      final result = playArena(
        a: (random) => HeuristicBot(Personality.farolero, random),
        b: (random) => HeuristicBot(Personality.prudente, random),
        pairs: 5,
      );
      final back = ArenaResult.fromJson(
        jsonDecode(jsonEncode(result.toJson())) as Map<String, Object?>,
      );
      expect(_arena(back), _arena(result));
      expect(back.a.envites, result.a.envites);
      expect(back.b.noQuieroLossesToOrdago, result.b.noQuieroLossesToOrdago);
      expect(back.pairs, result.pairs);
    });

    test('a score table survives it', () {
      final table = measureScores(
        matches: 3,
        seed: 2,
        bot: (random) => HeuristicBot(Personality.calculador, random),
      );
      final back = ScoreTable.fromJson(
        jsonDecode(jsonEncode(table.toJson())) as Map<String, Object?>,
      );
      expect(_scores(back), _scores(table));
    });

    test('merging adds every count', () {
      final one = playArena(
        a: (random) => HeuristicBot(Personality.farolero, random),
        b: (random) => HeuristicBot(Personality.prudente, random),
        pairs: 3,
      );
      final both = ArenaResult.merged([one, one]);
      expect(both.matches, 2 * one.matches);
      expect(both.winsA, 2 * one.winsA);
      expect(both.a.hands, 2 * one.a.hands);
      expect(both.b.quieros, 2 * one.b.quieros);
      expect(both.pairs, [for (final count in one.pairs) 2 * count]);
    });
  });
}
