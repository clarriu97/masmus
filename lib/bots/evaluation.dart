import 'dart:io';
import 'dart:isolate';
import 'dart:math';

/// [count] items split into consecutive ranges of at most [size].
List<(int, int)> chunksOf(int count, {int size = 10}) => [
  for (var from = 0; from < count; from += size)
    (from, min(from + size, count)),
];

/// Runs [run] on every range of [ranges], on up to [workers] isolates at a
/// time (by default one per processor), and returns the results in the
/// order of [ranges]: whatever merges them gets the same answer for any
/// number of workers. A queue hands the next range to whichever worker is
/// free, so slow cores don't hold the end of the run. [onResult] gets each
/// range's result as it comes, by its index; [onProgress] the items done so
/// far.
Future<List<R>> inParallel<R>(
  List<(int, int)> ranges,
  R Function(int from, int to) run, {
  int? workers,
  void Function(int index, R result)? onResult,
  void Function(int done)? onProgress,
}) async {
  if (workers != null && workers < 1) {
    throw ArgumentError.value(workers, 'workers', 'at least one');
  }
  final results = List<R?>.filled(ranges.length, null);
  var next = 0;
  var done = 0;
  Future<void> worker() async {
    while (next < ranges.length) {
      final index = next++;
      final (from, to) = ranges[index];
      final result = await _inIsolate(run, from, to);
      results[index] = result;
      onResult?.call(index, result);
      done += to - from;
      onProgress?.call(done);
    }
  }

  final count = min(workers ?? Platform.numberOfProcessors, ranges.length);
  await Future.wait([for (var i = 0; i < count; i++) worker()]);
  return results.cast<R>();
}

/// [inParallel] over [count] items in ranges of [chunk].
Future<List<R>> inChunks<R>({
  required int count,
  required R Function(int from, int to) run,
  int? workers,
  int chunk = 10,
  void Function(int index, R result)? onResult,
  void Function(int done)? onProgress,
}) => inParallel(
  chunksOf(count, size: chunk),
  run,
  workers: workers,
  onResult: onResult,
  onProgress: onProgress,
);

/// Built apart so that the closure sent to the isolate holds [run], [from]
/// and [to] only, never what the caller's closures hold (a progress sink
/// can't be sent).
Future<R> _inIsolate<R>(R Function(int from, int to) run, int from, int to) =>
    Isolate.run(() => run(from, to));
