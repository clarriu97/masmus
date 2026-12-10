import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/eval/bots.dart';
import '../../tool/eval/cache.dart';
import '../../tool/eval/progress.dart';
import '../../tool/eval/ref.dart';
import '../../tool/eval/runner.dart';

final _root = Directory.current.path;

Future<(int, String, List<String>)> _eval(
  List<String> args,
  Directory state,
) async {
  final out = StringBuffer();
  final said = <String>[];
  final code = await runEval(
    args,
    out: out,
    say: said.add,
    root: _root,
    state: state,
  );
  return (code, out.toString(), said);
}

void main() {
  late Directory state;

  setUp(() => state = Directory.systemTemp.createTempSync('eval_test'));
  tearDown(() => state.deleteSync(recursive: true));

  group('bots on the command line', () {
    test('are El Calculador unless a personality is named', () {
      expect(BotSpec.parse('strategic').name(), 'strategic:calculador');
      expect(BotSpec.parse('heuristic:farolero').name(), 'heuristic:farolero');
      expect(BotSpec.parse('random').name(), 'random');
    });

    test('of another commit keep their ref and personality', () {
      final spec = BotSpec.parse('ref@origin/master:prudente');
      expect(spec.isRef, isTrue);
      expect(spec.ref, 'origin/master');
      expect(spec.personality, 'prudente');
      expect(
        spec.name('0123456789abcdef0123456789abcdef01234567'),
        'ref@0123456789:prudente',
      );
      expect(spec.name(), 'ref@origin/master:prudente');
      expect(spec.cacheName, 'strategic:prudente');
    });

    test('that do not exist are refused', () {
      for (final text in ['clever', 'strategic:valiente', 'random:prudente']) {
        expect(() => BotSpec.parse(text), throwsFormatException, reason: text);
      }
    });
  });

  group('cache keys', () {
    String key({
      String run = 'arena',
      String code = 'abc',
      int target = 40,
      int from = 0,
    }) => chunkKey(
      run: run,
      measuring: 'm',
      bots: [(bot: 'strategic:calculador', code: code)],
      rules: {'target': target},
      from: from,
      to: from + 10,
    );

    test('change with the run, the code, the rules and the seeds', () {
      final base = key();
      expect(key(run: 'mirror'), isNot(base));
      expect(key(code: 'abd'), isNot(base));
      expect(key(target: 30), isNot(base));
      expect(key(from: 10), isNot(base));
      expect(key(), base);
    });

    test('change with the code that plays and tallies the matches', () {
      String keyWith(String measuring) => chunkKey(
        run: 'mirror',
        measuring: measuring,
        bots: const [],
        rules: const {},
        from: 0,
        to: 1,
      );
      expect(keyWith('a'), isNot(keyWith('b')));
    });

    test('hold the schema of the tallies, 2 since arenas count pairs', () {
      expect((jsonDecode(key()) as Map<String, Object?>)['schema'], 2);
    });
  });

  group('code', () {
    final working = CodeSource(_root);

    test('of a bot is its file and what it imports from lib/bots', () {
      expect(working.botFiles('lib/bots/strategic_bot.dart'), {
        'lib/bots/strategic_bot.dart',
        'lib/bots/bot.dart',
        'lib/bots/estimate.dart',
        'lib/bots/heuristic_bot.dart',
        'lib/bots/match_chance.dart',
      });
      expect(working.botFiles('lib/bots/random_bot.dart'), {
        'lib/bots/random_bot.dart',
        'lib/bots/bot.dart',
      });
    });

    test('is hashed alike in the working tree and in a commit', () {
      final head =
          (Process.runSync('git', [
                    'rev-parse',
                    'HEAD',
                  ], workingDirectory: _root).stdout
                  as String)
              .trim();
      final committed = CodeSource(_root, head);
      for (final files in [
        measuringFiles,
        working.botFiles('lib/bots/heuristic_bot.dart').toList(),
      ]) {
        final clean =
            Process.runSync('git', [
              'diff',
              '--quiet',
              'HEAD',
              '--',
              ...files,
            ], workingDirectory: _root).exitCode ==
            0;
        if (clean) {
          expect(working.hash(files), committed.hash(files));
        }
        expect(working.hash(files), hasLength(40));
      }
    });

    test('follows every import and export into lib/bots, whatever the '
        'file is named', () {
      final repo = Directory.systemTemp.createTempSync('eval-code-');
      addTearDown(() => repo.deleteSync(recursive: true));
      Process.runSync('git', ['init', '-q'], workingDirectory: repo.path);
      void write(String path, String text) => File('${repo.path}/$path')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(text);
      write(
        'lib/bots/strategic_bot.dart',
        "import 'dart:math';\n"
            "import '../game/cards.dart';\n"
            "import 'proto141.dart';\n"
            'import "Tuned_2.dart";\n'
            "import 'package:masmus/bots/by_package.dart';\n"
            "import 'package:masmus/game/rules.dart';\n"
            "export 'exported_3.dart';\n",
      );
      write('lib/bots/proto141.dart', "import 'sub/deep.dart';\n");
      write('lib/bots/sub/deep.dart', "import '../bot.dart';\n");
      for (final name in ['Tuned_2', 'by_package', 'exported_3', 'bot']) {
        write('lib/bots/$name.dart', '');
      }
      write('lib/game/cards.dart', '');
      final source = CodeSource(repo.path);
      final files = source.botFiles('lib/bots/strategic_bot.dart');
      expect(files, {
        'lib/bots/strategic_bot.dart',
        'lib/bots/proto141.dart',
        'lib/bots/sub/deep.dart',
        'lib/bots/bot.dart',
        'lib/bots/Tuned_2.dart',
        'lib/bots/by_package.dart',
        'lib/bots/exported_3.dart',
      });

      final before = source.hash(files);
      write('lib/bots/proto141.dart', "import 'sub/deep.dart';\n// 0.06\n");
      expect(
        source.hash(source.botFiles('lib/bots/strategic_bot.dart')),
        isNot(before),
      );
    });

    test('of different files hashes differently', () {
      expect(
        working.hash(['lib/bots/random_bot.dart']),
        isNot(working.hash(['lib/bots/heuristic_bot.dart'])),
      );
    });
  });

  group('the cache', () {
    test('reads back what it stored under the same key only', () {
      final cache = ResultCache(Directory('${state.path}/cache'));
      expect(cache.read('a'), isNull);
      cache.write('a', {'wins': 3});
      expect(cache.read('a'), {'wins': 3});
      expect(cache.read('b'), isNull);
    });

    test('takes a damaged file for a missing one', () {
      final cache = ResultCache(Directory('${state.path}/cache'))
        ..write('a', {'wins': 3});
      for (final file in Directory('${state.path}/cache').listSync()) {
        (file as File).writeAsStringSync('{not json');
      }
      expect(cache.read('a'), isNull);
    });
  });

  test('the bots of another commit import the working tree\'s engine', () {
    const source = '''
import '../game/cards.dart';
import 'bot.dart';
import 'bot.dart' show Bot;
import 'estimate.dart';
import 'package:masmus/bots/match_chance.dart';
import 'package:masmus/bots/bot.dart';
''';
    expect(rewriteImports(source), '''
import 'package:masmus/game/cards.dart';
import 'package:masmus/bots/bot.dart';
import 'package:masmus/bots/bot.dart' show Bot;
import 'estimate.dart';
import 'match_chance.dart';
import 'package:masmus/bots/bot.dart';
''');
  });

  group('progress', () {
    test('says how far, how fast and how long is left', () {
      var now = DateTime(2026);
      final lines = <String>[];
      final progress = Progress(
        'Arena',
        1000,
        write: lines.add,
        now: () => now,
      );
      now = now.add(const Duration(seconds: 5));
      progress.update(50);
      expect(lines, isEmpty);
      now = now.add(const Duration(seconds: 5));
      progress.update(100);
      expect(lines, ['Arena: 100/1000 (10 %), 10.0/s, 1m 30s left']);
      progress.update(1000);
      expect(lines, hasLength(1));
    });

    test('warns once when the rate falls by a third', () {
      var now = DateTime(2026);
      final lines = <String>[];
      final progress = Progress(
        'Refit',
        100000,
        write: lines.add,
        now: () => now,
      );
      var done = 0;
      for (var second = 1; second <= 300; second++) {
        now = now.add(const Duration(seconds: 1));
        done += second <= 120 ? 30 : 10;
        progress.update(done);
      }
      final warnings = lines.where((line) => line.contains('fell'));
      expect(warnings, hasLength(1));
      expect(warnings.single, contains('from 30.0/s'));
    });

    test('durations read as a person says them', () {
      expect(spoken(const Duration(seconds: 42)), '42 s');
      expect(spoken(const Duration(seconds: 65)), '1 min 5 s');
      expect(spoken(const Duration(minutes: 125)), '2 h 5 min');
    });
  });

  group('the lock', () {
    test('of a process that is gone is taken', () async {
      final path = '${state.path}/lock';
      Link(path).createSync('999999 old');
      final lock = RunLock(path);
      final said = <String>[];
      await lock.take('new', said.add);
      expect(Link(path).targetSync(), '$pid new');
      expect(said, isEmpty);
      lock.release();
      expect(Link(path).existsSync(), isFalse);
    });

    test('of a live process is waited for', () async {
      final path = '${state.path}/lock';
      Link(path).createSync('$pid other run');
      final said = <String>[];
      final taking = RunLock(path).take('new', said.add);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(said.single, contains('other run'));
      Link(path).deleteSync();
      await taking;
      expect(Link(path).targetSync(), '$pid new');
    });
  });

  group('a run', () {
    test('reports an arena with its bots, seeds and result', () async {
      final (code, out, _) = await _eval([
        'arena',
        'heuristic',
        'random',
        '--pairs',
        '12',
        '--workers',
        '3',
      ], state);
      expect(code, 0);
      expect(out, contains('### Arena: heuristic:calculador vs random'));
      expect(out, contains('seeds 0–11, 24 matches'));
      expect(out, contains('| Matches won |'));
      expect(out, contains('95 % over 12 pairs'));
      expect(out, contains('won in both matches / one / neither'));
      expect(out, contains('3 workers'));
    });

    test('reads back the chunks it played, whatever the workers', () async {
      final args = ['arena', 'heuristic', 'random', '--pairs', '30'];
      final (_, first, _) = await _eval([...args, '--workers', '1'], state);
      final (_, again, _) = await _eval([...args, '--workers', '4'], state);
      final (_, more, _) = await _eval([
        'arena',
        'heuristic',
        'random',
        '--pairs',
        '60',
      ], state);
      expect(first, isNot(contains('from the cache')));
      expect(again, contains('(100 % from the cache)'));
      expect(more, contains('(50 % from the cache)'));
      String table(String report) =>
          report.split('\n').where((line) => line.startsWith('|')).join('\n');
      expect(table(again), table(first));
    });

    test('writes the raw tallies when asked', () async {
      final json = File('${state.path}/out.json');
      await _eval([
        'mirror',
        'heuristic',
        '--matches',
        '6',
        '--json',
        json.path,
      ], state);
      final runs =
          (jsonDecode(json.readAsStringSync()) as Map<String, Object?>)['runs']!
              as List<Object?>;
      final result =
          (runs.single! as Map<String, Object?>)['result']!
              as Map<String, Object?>;
      expect(result['matches'], 6);
    });

    test('exits with an error when the drift check fails', () async {
      final (code, out, _) = await _eval([
        'drift',
        'random',
        '--matches',
        '200',
      ], state);
      expect(out, contains('### Drift of matchChance to 40'));
      expect(out, contains('### Drift of matchChance to 30'));
      expect(code, out.contains('**Passes**') ? 0 : 1);
    });

    test('plays the bots of another commit beside today\'s', () async {
      final (code, out, _) = await _eval([
        'arena',
        'strategic',
        'ref@HEAD',
        '--pairs',
        '2',
      ], state);
      expect(code, 0);
      expect(out, matches(RegExp('vs ref@[0-9a-f]{10}:calculador')));
      expect(out, contains('4 matches'));
    }, timeout: const Timeout(Duration(minutes: 3)));

    test('refuses a commit whose engine is not today\'s', () async {
      final first =
          (Process.runSync('git', [
                    'rev-list',
                    '--max-parents=0',
                    'HEAD',
                  ], workingDirectory: _root).stdout
                  as String)
              .trim()
              .split('\n')
              .first;
      final shallow =
          (Process.runSync('git', [
                    'rev-parse',
                    '--is-shallow-repository',
                  ], workingDirectory: _root).stdout
                  as String)
              .trim() ==
          'true';
      if (shallow) {
        markTestSkipped('a shallow clone has no other commit');
        return;
      }
      final (code, _, said) = await _eval([
        'arena',
        'strategic',
        'ref@$first',
        '--pairs',
        '2',
      ], state);
      expect(code, 65);
      expect(said.join(), contains('can\'t share one engine'));
    });

    test('refuses what it does not know', () async {
      for (final args in [
        <String>[],
        ['arena', 'strategic'],
        ['arena', 'strategic', 'heuristic', '--target', '35'],
        ['mirror', 'strategic', '--colour', 'red'],
        ['arena', 'strategic', 'ref@no-such-ref'],
        ['arena', 'strategic', 'heuristic', '--workers', '0'],
        ['arena', 'strategic', 'heuristic', '--matches', '10'],
        ['mirror', 'strategic', '--pairs', '10'],
        ['mirror', 'strategic', '--ref', 'master'],
      ]) {
        final (code, _, said) = await _eval(args, state);
        expect(code, 64, reason: '$args');
        expect(said, isNotEmpty);
      }
    });
  });
}
