import 'dart:convert';
import 'dart:io';

/// Raises this when the tallies a run stores change meaning, so old entries
/// are not read back.
const cacheSchema = 2;

/// The tallies of every chunk already played, one JSON file each, keyed by
/// everything that decides them: the run, the bots and the code of each,
/// the rules and the seeds. A run plays only the chunks it lacks.
final class ResultCache {
  ResultCache(this.directory);

  final Directory directory;

  /// What [key] stored, or null. A file whose key differs (a hash collision)
  /// or that can't be read counts as missing.
  Map<String, Object?>? read(String key) {
    final file = _file(key);
    if (!file.existsSync()) {
      return null;
    }
    try {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      return json['key'] == key
          ? json['result'] as Map<String, Object?>?
          : null;
    } on FormatException {
      return null;
    }
  }

  void write(String key, Map<String, Object?> result) {
    directory.createSync(recursive: true);
    final file = _file(key);
    final temporary = File('${file.path}.tmp')
      ..writeAsStringSync(jsonEncode({'key': key, 'result': result}));
    temporary.renameSync(file.path);
  }

  File _file(String key) =>
      File('${directory.path}/${fnv64(key).toRadixString(16)}.json');
}

/// 64-bit FNV-1a of [text]'s UTF-8 bytes (as Dart's 64-bit ints wrap).
int fnv64(String text) {
  var hash = 0xcbf29ce484222325;
  for (final byte in utf8.encode(text)) {
    hash = (hash ^ byte) * 0x100000001b3;
  }
  return hash;
}

/// The cache key of one chunk: a canonical JSON of what decides it, the
/// code that plays and tallies the matches ([measuring]) and each bot's own
/// code included.
String chunkKey({
  required String run,
  required String measuring,
  required List<({String bot, String code})> bots,
  required Map<String, Object?> rules,
  required int from,
  required int to,
}) => jsonEncode({
  'schema': cacheSchema,
  'run': run,
  'measuring': measuring,
  'bots': [
    for (final (:bot, :code) in bots) {'bot': bot, 'code': code},
  ],
  'rules': rules,
  'seeds': [from, to],
});

/// What plays and tallies a match, apart from the bots: the engine, the
/// bots' interface, and the arena, mirror and score tallies.
const measuringFiles = [
  'lib/game',
  'lib/bots/bot.dart',
  'lib/bots/arena.dart',
  'lib/bots/mirror.dart',
  'lib/bots/match_chance_fit.dart',
];

/// The code of the working tree under [root] ([sha] null) or of commit
/// [sha]: its Dart files and their git blob hashes.
final class CodeSource {
  CodeSource(this.root, [this.sha]);

  final String root;
  final String? sha;

  /// The Dart files [path] stands for: itself, or every one under it.
  List<String> files(String path) {
    if (sha != null) {
      return _git(root, [
        'ls-tree',
        '-r',
        '--name-only',
        sha!,
        '--',
        path,
      ]).split('\n').where((file) => file.endsWith('.dart')).toList();
    }
    if (File('$root/$path').existsSync()) {
      return [path];
    }
    final folder = Directory('$root/$path');
    if (!folder.existsSync()) {
      return const [];
    }
    return [
      for (final entity in folder.listSync(recursive: true))
        if (entity is File && entity.path.endsWith('.dart'))
          entity.path.substring(root.length + 1),
    ];
  }

  String read(String path) => sha == null
      ? File('$root/$path').readAsStringSync()
      : _git(root, ['show', '$sha:$path']);

  /// Git's hash of a listing of [paths]' files and their blob hashes: the
  /// same for the working tree and a commit whenever the files agree.
  String hash(Iterable<String> paths) {
    final files = {for (final path in paths) ...this.files(path)}.toList()
      ..sort();
    final blobs = sha == null
        ? _git(root, ['hash-object', '--', ...files]).split('\n')
        : [
            for (final file in files) _git(root, ['rev-parse', '$sha:$file']),
          ];
    final listing = File('${Directory.systemTemp.path}/eval-listing-$pid')
      ..writeAsStringSync(
        [for (final (i, file) in files.indexed) '$file ${blobs[i]}\n'].join(),
      );
    try {
      return _git(root, ['hash-object', listing.path]);
    } finally {
      listing.deleteSync();
    }
  }

  /// [entry] and every file of `lib/bots/` it imports or exports, directly
  /// or not. What lies outside `lib/bots/`, as the engine, is not followed:
  /// [measuringFiles] covers it.
  Set<String> botFiles(String entry) {
    final found = <String>{};
    final pending = [entry];
    final directive = RegExp(
      r"""^(?:import|export)\s+['"]([^'"]+\.dart)['"]""",
      multiLine: true,
    );
    while (pending.isNotEmpty) {
      final file = pending.removeLast();
      if (!found.add(file)) {
        continue;
      }
      for (final match in directive.allMatches(read(file))) {
        final uri = match.group(1)!;
        final path = uri.startsWith('package:masmus/')
            ? 'lib/${uri.substring('package:masmus/'.length)}'
            : Uri.parse(file).resolve(uri).toString();
        if (path.startsWith('lib/bots/')) {
          pending.add(path);
        }
      }
    }
    return found;
  }
}

String _git(String root, List<String> arguments) {
  final result = Process.runSync('git', arguments, workingDirectory: root);
  if (result.exitCode != 0) {
    throw StateError('git ${arguments.join(' ')}: ${result.stderr}');
  }
  return (result.stdout as String).trim();
}

/// Where the cache and the lock live unless told: beside the repository's
/// git folder, shared by every worktree, so one run at a time uses the
/// computer and an issue reads back what the one before measured.
String defaultState(String root) =>
    '${_git(root, ['rev-parse', '--path-format=absolute', '--git-common-dir'])}/eval';

/// Lets one run at a time use the computer: runs measured side by side
/// split the same throughput and heat each other. The lock is a symbolic
/// link whose target names its holder, created in one step.
final class RunLock {
  RunLock(this.path);

  final String path;

  /// Takes the lock, waiting while a live process holds it. [say] hears who
  /// it waits for.
  Future<void> take(String what, void Function(String) say) async {
    Directory(path).parent.createSync(recursive: true);
    var told = false;
    while (true) {
      try {
        Link(path).createSync('$pid $what');
        return;
      } on FileSystemException {
        final holder = _holder();
        if (holder == null) {
          continue;
        }
        if (!_alive(holder.$1)) {
          _removeStale();
          continue;
        }
        if (!told) {
          say(
            'waiting for another run to end: ${holder.$2} (pid ${holder.$1})',
          );
          told = true;
        }
        await Future<void>.delayed(const Duration(seconds: 5));
      }
    }
  }

  void release() {
    if (_holder()?.$1 == pid) {
      Link(path).deleteSync();
    }
  }

  (int, String)? _holder() {
    try {
      final text = Link(path).targetSync();
      final space = text.indexOf(' ');
      final holder = int.tryParse(space < 0 ? text : text.substring(0, space));
      return holder == null ? (0, text) : (holder, text.substring(space + 1));
    } on FileSystemException {
      return null;
    }
  }

  void _removeStale() {
    try {
      Link(path).deleteSync();
    } on FileSystemException {
      return;
    }
  }

  static bool _alive(int process) =>
      process > 0 && Process.runSync('ps', ['-p', '$process']).exitCode == 0;
}
