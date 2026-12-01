import 'dart:convert';
import 'dart:io';

/// Raises this when the tallies a run stores change meaning, so old entries
/// are not read back.
const cacheSchema = 1;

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

/// The cache key of one chunk: a canonical JSON of what decides it.
String chunkKey({
  required String run,
  required List<({String bot, String code})> bots,
  required Map<String, Object?> rules,
  required int from,
  required int to,
}) => jsonEncode({
  'schema': cacheSchema,
  'run': run,
  'bots': [
    for (final (:bot, :code) in bots) {'bot': bot, 'code': code},
  ],
  'rules': rules,
  'seeds': [from, to],
});

/// The folders whose code decides what a bot does and how a match goes.
const codeFolders = ['lib/bots', 'lib/game'];

/// Identifies the code of [codeFolders] in the working tree under [root]:
/// git's hash of a listing of each file's path and blob hash, as [codeAt]
/// computes it for a commit, so both agree whenever the files do.
String workingCode(String root) {
  final files = [
    for (final folder in codeFolders)
      for (final entity in Directory('$root/$folder').listSync(recursive: true))
        if (entity is File) entity.path.substring(root.length + 1),
  ]..sort();
  final blobs = _git(root, ['hash-object', '--', ...files]).split('\n');
  return _listingHash(root, {
    for (final (i, file) in files.indexed) file: blobs[i],
  });
}

/// [workingCode] of commit [sha].
String codeAt(String root, String sha) {
  final listing = <String, String>{};
  for (final line in _git(root, [
    'ls-tree',
    '-r',
    sha,
    '--',
    ...codeFolders,
  ]).split('\n')) {
    if (line.isEmpty) {
      continue;
    }
    final [meta, path] = line.split('\t');
    listing[path] = meta.split(' ')[2];
  }
  return _listingHash(root, listing);
}

String _listingHash(String root, Map<String, String> blobs) {
  final paths = blobs.keys.toList()..sort();
  final listing = File('${Directory.systemTemp.path}/eval-listing-$pid')
    ..writeAsStringSync(
      [for (final path in paths) '$path ${blobs[path]}\n'].join(),
    );
  try {
    return _git(root, ['hash-object', listing.path]);
  } finally {
    listing.deleteSync();
  }
}

String _git(String root, List<String> arguments) {
  final result = Process.runSync('git', arguments, workingDirectory: root);
  if (result.exitCode != 0) {
    throw StateError('git ${arguments.join(' ')}: ${result.stderr}');
  }
  return (result.stdout as String).trim();
}

/// Lets one run at a time use the computer: runs measured side by side
/// split the same throughput and heat each other.
final class RunLock {
  RunLock(this.file);

  final File file;

  /// Takes the lock, waiting while a live process holds it. [say] hears who
  /// it waits for.
  Future<void> take(String what, void Function(String) say) async {
    file.parent.createSync(recursive: true);
    var told = false;
    while (true) {
      try {
        file.createSync(exclusive: true);
        file.writeAsStringSync('$pid $what');
        return;
      } on FileSystemException {
        final holder = _holder();
        if (holder == null || !_alive(holder.$1)) {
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
      file.deleteSync();
    }
  }

  (int, String)? _holder() {
    try {
      final text = file.readAsStringSync();
      final space = text.indexOf(' ');
      final holder = int.tryParse(space < 0 ? text : text.substring(0, space));
      return holder == null ? null : (holder, text.substring(space + 1));
    } on FileSystemException {
      return null;
    }
  }

  void _removeStale() {
    try {
      file.deleteSync();
    } on FileSystemException {
      return;
    }
  }

  static bool _alive(int process) =>
      Process.runSync('kill', ['-0', '$process']).exitCode == 0;
}
