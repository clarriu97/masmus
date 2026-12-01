import 'dart:io';

/// The computer a run goes on: what the report says it ran on, and how many
/// workers fill it.
final class Machine {
  const Machine({
    required this.name,
    required this.cores,
    this.performanceCores,
    this.efficiencyCores,
    this.memoryBytes,
  });

  /// Reads the processor, its cores of each kind and the memory on macOS;
  /// elsewhere what the platform says.
  factory Machine.detect() {
    if (Platform.isMacOS) {
      String? sysctl(String key) {
        final result = Process.runSync('sysctl', ['-n', key]);
        return result.exitCode == 0 ? (result.stdout as String).trim() : null;
      }

      return Machine(
        name: sysctl('machdep.cpu.brand_string') ?? 'Mac',
        cores: Platform.numberOfProcessors,
        performanceCores: int.tryParse(
          sysctl('hw.perflevel0.logicalcpu') ?? '',
        ),
        efficiencyCores: int.tryParse(sysctl('hw.perflevel1.logicalcpu') ?? ''),
        memoryBytes: int.tryParse(sysctl('hw.memsize') ?? ''),
      );
    }
    final cpuinfo = File('/proc/cpuinfo');
    final meminfo = File('/proc/meminfo');
    final model = cpuinfo.existsSync()
        ? RegExp(
            r'^model name\s*:\s*(.+)$',
            multiLine: true,
          ).firstMatch(cpuinfo.readAsStringSync())?.group(1)
        : null;
    final memory = meminfo.existsSync()
        ? RegExp(
            r'^MemTotal:\s*(\d+) kB',
            multiLine: true,
          ).firstMatch(meminfo.readAsStringSync())?.group(1)
        : null;
    return Machine(
      name: model ?? Platform.operatingSystem,
      cores: Platform.numberOfProcessors,
      memoryBytes: memory == null ? null : int.parse(memory) * 1024,
    );
  }

  final String name;
  final int cores;
  final int? performanceCores;
  final int? efficiencyCores;
  final int? memoryBytes;

  /// Every core: on the M4 ten workers run 5.5× one, and more than the
  /// cores gain nothing.
  int get defaultWorkers => cores;

  String describe() {
    final kinds = performanceCores != null && efficiencyCores != null
        ? ' ($performanceCores performance + $efficiencyCores efficiency)'
        : '';
    final memory = memoryBytes == null
        ? ''
        : ', ${(memoryBytes! / (1 << 30)).round()} GB';
    return '$name, $cores cores$kinds$memory';
  }
}

/// Keeps the computer from sleeping while this process runs: a sleeping Mac
/// leaves a long run barely moving. Returns a warning when it can't.
Future<String?> keepAwake() async {
  final (command, arguments) = Platform.isMacOS
      ? ('caffeinate', ['-i', '-w', '$pid'])
      : Platform.isLinux
      ? (
          'systemd-inhibit',
          [
            '--what=sleep:idle',
            '--who=tool/eval.dart',
            '--why=measuring the bots',
            'tail',
            '--pid=$pid',
            '-f',
            '/dev/null',
          ],
        )
      : (null, const <String>[]);
  if (command == null) {
    return 'cannot keep ${Platform.operatingSystem} awake; '
        'keep it from sleeping yourself';
  }
  try {
    await Process.start(command, arguments, mode: ProcessStartMode.detached);
    return null;
  } on ProcessException {
    return 'cannot run $command to keep the computer awake; '
        'keep it from sleeping yourself';
  }
}
