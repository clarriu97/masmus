import 'dart:convert';
import 'dart:io';

import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/evaluation.dart';
import 'package:masmus/bots/match_chance_fit.dart';
import 'package:masmus/bots/mirror.dart';
import 'package:masmus/game/rules.dart';

import 'bots.dart';
import 'cache.dart';
import 'machine.dart';
import 'progress.dart';
import 'ref.dart';
import 'report.dart';

const usage = '''
Measures the bots on every core and prints a Markdown report.

  dart run tool/eval.dart <run> [options]

Runs:
  arena A B          duplicate matches of A against B (--pairs, 10000)
  mirror BOT         BOT in four seats: hands, ends, órdagos and openings by lead band,
                     where the tantos come from
  refit [BOT]        refit of matchChance's a and m (--matches, 20000)
  drift [BOT]        the strict drift check of match_chance_fit_test.dart,
                     to 40 and 30 unless --target says
  issue              everything a bot issue measures, against --ref

Bots: strategic[:personality], heuristic[:personality], random, or
ref@<git-ref>[:personality] for the StrategicBot of another commit.

Options:
  --pairs N          arena deals, each played from both sides
  --matches N        matches of mirror, refit, drift, and of each run of issue
  --seed S           first seed (arena 0, mirror 0, refit 1, drift 100001)
  --target 40|30     the target (40; issue runs both where it measures both)
  --ref REF          the bot issue compares against (master)
  --workers N        isolates at a time (every core)
  --no-cache         play every chunk again
  --json FILE        also write every result's raw tallies
  --state DIR        where the cache and the lock live (.dart_tool/eval)''';

/// One measurement: [count] pairs (arena) or matches from [seed] on.
final class _Run {
  _Run(this.kind, this.title, this.bots, this.count, this.seed, this.target);

  /// arena, mirror, refit or drift.
  final String kind;
  final String title;
  final List<BotSpec> bots;
  final int count;
  final int seed;
  final int target;

  /// Chunks share their tallies between refit and drift: both are scores.
  String get tallies => switch (kind) {
    'refit' || 'drift' => 'scores',
    _ => kind,
  };

  int get chunk => kind == 'arena' ? 10 : 20;

  int get matches => kind == 'arena' ? 2 * count : count;
}

/// Runs the evaluation [args] ask for; returns the exit code. [refBots]
/// holds the bots of other commits once a generated entry point has
/// registered them (see `writeRefEntry`).
Future<int> runEval(
  List<String> args, {
  Map<String, RefBot> refBots = const {},
  StringSink? out,
  void Function(String line)? say,
  String? root,
  Directory? state,
  int? workers,
}) async {
  final output = out ?? stdout;
  final void Function(String) tell = say ?? stderr.writeln;
  final home = root ?? Directory.current.path;
  final List<_Run> runs;
  final Map<String, String> options;
  try {
    (runs, options) = _parse(args);
  } on FormatException catch (error) {
    tell('${error.message}\n\n$usage');
    return 64;
  }

  final shas = <String, String>{};
  for (final spec in [for (final run in runs) ...run.bots]) {
    if (spec.isRef && !shas.containsKey(spec.ref)) {
      try {
        shas[spec.ref!] = resolveRef(home, spec.ref!);
      } on FormatException catch (error) {
        tell(error.message);
        return 64;
      }
    }
  }
  final folder = state ?? Directory(options['state'] ?? defaultState(home));
  final missing = shas.values.where((sha) => !refBots.containsKey(sha));
  if (missing.isNotEmpty) {
    return _runWithRefs(
      home,
      missing.toSet(),
      [for (final arg in args) _pinRef(arg, shas), '--state', folder.path],
      output,
      tell,
    );
  }

  final working = CodeSource(home);
  final measuring = working.hash(measuringFiles);
  final codes = <String, String>{};
  String codeOf(BotSpec spec) => codes.putIfAbsent(spec.name(), () {
    final source = spec.isRef ? CodeSource(home, shas[spec.ref]) : working;
    return source.hash(source.botFiles(spec.entry));
  });
  for (final spec in [for (final run in runs) ...run.bots]) {
    codeOf(spec);
  }

  final lock = RunLock('${folder.path}/lock');
  await lock.take(args.join(' '), tell);
  try {
    final awake = await keepAwake();
    if (awake != null) {
      tell(awake);
    }
    final machine = Machine.detect();
    final count =
        workers ?? int.parse(options['workers'] ?? '${machine.defaultWorkers}');
    final cache = options.containsKey('no-cache')
        ? null
        : ResultCache(Directory('${folder.path}/cache'));
    final clock = Stopwatch()..start();
    final records = <Map<String, Object?>>[];
    var exit = 0;
    for (final run in runs) {
      final bots = [
        for (final spec in run.bots)
          (
            spec: spec,
            name: spec.name(shas[spec.ref]),
            cacheName: spec.cacheName,
            code: codeOf(spec),
          ),
      ];
      final rules = Rules(target: run.target);
      final ranges = chunksOf(run.count, size: run.chunk);
      String key((int, int) range) => chunkKey(
        run: run.tallies,
        measuring: measuring,
        bots: [for (final bot in bots) (bot: bot.cacheName, code: bot.code)],
        rules: rules.toJson(),
        from: run.seed + range.$1,
        to: run.seed + range.$2,
      );
      final results = List<Map<String, Object?>?>.filled(ranges.length, null);
      for (final (i, range) in ranges.indexed) {
        results[i] = cache?.read(key(range));
      }
      final missingChunks = [
        for (final (i, result) in results.indexed)
          if (result == null) i,
      ];
      final cached = ranges.length - missingChunks.length;
      final already = [
        for (final (i, range) in ranges.indexed)
          if (results[i] != null) range.$2 - range.$1,
      ].fold(0, (sum, n) => sum + n);
      final progress = Progress(run.title, run.count, write: tell);
      final todo = [for (final i in missingChunks) ranges[i]];
      await inParallel(
        todo,
        _chunk(
          run.tallies,
          [
            for (final bot in bots)
              bot.spec.factory(sha: shas[bot.spec.ref], refBots: refBots),
          ],
          run.seed,
          rules,
        ),
        workers: count,
        onProgress: (done) => progress.update(already + done),
        onResult: (j, result) {
          final i = missingChunks[j];
          results[i] = result;
          cache?.write(key(ranges[i]), result);
        },
      );
      final (report, failed) = _report(run, results.cast(), bots);
      if (failed) {
        exit = 1;
      }
      output.writeln('''
### ${run.title}

${[for (final bot in bots) '`${bot.name}` (code ${bot.code.substring(0, 10)})'].join(' against ')}, to ${run.target}, seeds ${run.seed}–${run.seed + run.count - 1}, ${run.matches} matches${cached == 0 ? '' : ' (${(100 * cached / ranges.length).round()} % from the cache)'}, ${spoken(progress.elapsed)}.

$report
''');
      records.add({
        'title': run.title,
        'kind': run.kind,
        'bots': [
          for (final bot in bots) {'bot': bot.name, 'code': bot.code},
        ],
        'target': run.target,
        'seeds': [run.seed, run.seed + run.count],
        'result': _merged(run.tallies, results.cast()),
      });
    }
    output.writeln(
      '_${machine.describe()}; $count workers; ${spoken(clock.elapsed)} in all._',
    );
    final json = options['json'];
    if (json != null) {
      File(json).writeAsStringSync(jsonEncode({'runs': records}));
    }
    return exit;
  } finally {
    lock.release();
  }
}

/// The chunk function of [tallies]: plays seeds [seed] + from to [seed] +
/// to and returns their tallies as JSON. Built apart so the closure sent to
/// each isolate holds nothing but these values.
Map<String, Object?> Function(int, int) _chunk(
  String tallies,
  List<BotFactory> bots,
  int seed,
  Rules rules,
) => switch (tallies) {
  'arena' => (from, to) => playArena(
    a: bots[0],
    b: bots[1],
    pairs: to - from,
    seed: seed + from,
    rules: rules,
  ).toJson(),
  'mirror' => (from, to) => playMirror(
    bot: bots[0],
    matches: to - from,
    seed: seed + from,
    rules: rules,
  ).toJson(),
  _ => (from, to) => measureScores(
    matches: to - from,
    seed: seed + from,
    rules: rules,
    bot: bots[0],
  ).toJson(),
};

Map<String, Object?> _merged(
  String tallies,
  List<Map<String, Object?>> results,
) {
  switch (tallies) {
    case 'arena':
      return ArenaResult.merged(results.map(ArenaResult.fromJson)).toJson();
    case 'mirror':
      final sum = MirrorTally();
      results.map(MirrorTally.fromJson).forEach(sum.add);
      return sum.toJson();
    default:
      final sum = ScoreTable();
      results.map(ScoreTable.fromJson).forEach(sum.addAll);
      return sum.toJson();
  }
}

(String, bool) _report(
  _Run run,
  List<Map<String, Object?>> results,
  List<({BotSpec spec, String name, String cacheName, String code})> bots,
) {
  final merged = _merged(run.tallies, results);
  switch (run.kind) {
    case 'arena':
      return (
        arenaReport(
          ArenaResult.fromJson(merged),
          a: bots[0].name,
          b: bots[1].name,
        ),
        false,
      );
    case 'mirror':
      return (mirrorReport(MirrorTally.fromJson(merged)), false);
    case 'refit':
      return (
        refitReport(ScoreTable.fromJson(merged), target: run.target),
        false,
      );
    default:
      final table = ScoreTable.fromJson(merged);
      return (
        driftReport(table, target: run.target),
        driftFailures(table, target: run.target).isNotEmpty,
      );
  }
}

(List<_Run>, Map<String, String>) _parse(List<String> args) {
  final positional = <String>[];
  final options = <String, String>{};
  for (var i = 0; i < args.length; i++) {
    final arg = args[i];
    if (arg == '--no-cache') {
      options['no-cache'] = '';
    } else if (arg.startsWith('--')) {
      if (i + 1 >= args.length) {
        throw FormatException('$arg needs a value');
      }
      options[arg.substring(2)] = args[++i];
    } else {
      positional.add(arg);
    }
  }
  const known = {
    'pairs',
    'matches',
    'seed',
    'target',
    'ref',
    'workers',
    'no-cache',
    'json',
    'state',
  };
  for (final option in options.keys) {
    if (!known.contains(option)) {
      throw FormatException('No option --$option');
    }
  }
  int number(String name, int fallback) {
    final text = options[name];
    final value = text == null ? fallback : int.tryParse(text);
    if (value == null || value <= 0 && name != 'seed') {
      throw FormatException('--$name takes a positive number');
    }
    return value;
  }

  number('workers', 1);
  final target = number('target', 40);
  if (target != 40 && target != 30) {
    throw const FormatException('--target is 40 or 30');
  }
  if (positional.isEmpty) {
    throw const FormatException('Which run?');
  }
  final [kind, ...names] = positional;
  if (options.containsKey('pairs') && kind != 'arena') {
    throw FormatException('--pairs is for an arena; $kind takes --matches');
  }
  if (options.containsKey('matches') && kind == 'arena') {
    throw const FormatException('An arena takes --pairs');
  }
  if (options.containsKey('ref') && kind != 'issue') {
    throw FormatException('--ref is for issue; name the bot ref@REF in $kind');
  }
  final bots = names.map(BotSpec.parse).toList();
  final strategic = BotSpec.parse('strategic');
  final runs = switch (kind) {
    'arena' when bots.length == 2 => [
      _Run(
        'arena',
        'Arena: ${bots[0].name()} vs ${bots[1].name()}',
        bots,
        number('pairs', 10000),
        number('seed', 0),
        target,
      ),
    ],
    'mirror' when bots.length == 1 => [
      _Run(
        'mirror',
        'Mirror matches: ${bots[0].name()}',
        bots,
        number('matches', 20000),
        number('seed', 0),
        target,
      ),
    ],
    'refit' || 'drift' when bots.length <= 1 => [
      for (final each
          in kind == 'drift' && !options.containsKey('target')
              ? const [40, 30]
              : [target])
        _Run(
          kind,
          kind == 'refit'
              ? 'The chance of winning a juego to $each'
              : 'Drift of matchChance to $each',
          bots.isEmpty ? [strategic] : bots,
          number('matches', 20000),
          number('seed', kind == 'refit' ? 1 : 100001),
          each,
        ),
    ],
    'issue' when bots.isEmpty => _issue(
      strategic,
      BotSpec.parse('ref@${options['ref'] ?? 'master'}'),
      number('matches', 20000) ~/ 2 * 2,
    ),
    _ => throw FormatException('Not a run: ${positional.join(' ')}'),
  };
  return (runs, options);
}

/// Everything one bot issue measures: the new bot against the one at the
/// ref, both against HeuristicBot, both in mirror matches, and the refit
/// and drift check of matchChance, with [matches] matches each.
List<_Run> _issue(BotSpec bot, BotSpec ref, int matches) {
  final heuristic = BotSpec.parse('heuristic');
  final pairs = matches ~/ 2;
  return [
    for (final target in [40, 30])
      _Run(
        'arena',
        'Arena to $target: new vs ref',
        [bot, ref],
        pairs,
        0,
        target,
      ),
    _Run('arena', 'Arena: new vs heuristic', [bot, heuristic], pairs, 0, 40),
    _Run('arena', 'Arena: ref vs heuristic', [ref, heuristic], pairs, 0, 40),
    _Run('mirror', 'Mirror matches: new', [bot], matches, 0, 40),
    _Run('mirror', 'Mirror matches: ref', [ref], matches, 0, 40),
    for (final target in [40, 30])
      _Run(
        'refit',
        'The chance of winning a juego to $target',
        [bot],
        matches,
        1,
        target,
      ),
    for (final target in [40, 30])
      _Run(
        'drift',
        'Drift of matchChance to $target',
        [bot],
        matches,
        100001,
        target,
      ),
  ];
}

/// [arg] with the commit [shas] resolved it to in place of a ref, so the
/// process that plays plays the very commit this one resolved.
String _pinRef(String arg, Map<String, String> shas) {
  for (final MapEntry(key: ref, value: sha) in shas.entries) {
    if (arg == ref) {
      return sha;
    }
    if (arg.startsWith('ref@$ref') &&
        (arg.length == 4 + ref.length || arg[4 + ref.length] == ':')) {
      return 'ref@$sha${arg.substring(4 + ref.length)}';
    }
  }
  return arg;
}

/// Writes and compiles an entry point with the bots of [shas] and runs the
/// same [args] through it.
Future<int> _runWithRefs(
  String root,
  Set<String> shas,
  List<String> args,
  StringSink output,
  void Function(String) tell,
) async {
  for (final sha in shas) {
    final why = whyNotPlayable(root, sha);
    if (why != null) {
      tell(why);
      return 65;
    }
  }
  if (shas.length > 1) {
    tell('One ref at a time.');
    return 64;
  }
  final entry = writeRefEntry(root, shas.single);
  final binary = entry.path.replaceAll(RegExp(r'\.dart$'), '');
  tell('Compiling the bots of ${shas.single.substring(0, 10)}…');
  final compiled = await Process.run('dart', [
    'compile',
    'exe',
    entry.path,
    '-o',
    binary,
  ], workingDirectory: root);
  if (compiled.exitCode != 0) {
    tell('${compiled.stdout}${compiled.stderr}');
    return 70;
  }
  final child = await Process.start(binary, args, workingDirectory: root);
  await Future.wait([
    child.stdout.transform(utf8.decoder).forEach(output.write),
    child.stderr
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .forEach(tell),
  ]);
  return child.exitCode;
}
