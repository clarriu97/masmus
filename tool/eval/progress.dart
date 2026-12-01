/// Reports how a long run goes: done of total, the rate over the last
/// minute and the time left, every [every]. Warns once when the rate falls
/// by a third from the best minute: the computer is throttling, or
/// something else is running on it.
final class Progress {
  Progress(
    this.what,
    this.total, {
    required this.write,
    DateTime Function()? now,
    this.every = const Duration(seconds: 10),
  }) : _now = now ?? DateTime.now {
    _start = _now();
    _last = _start;
    _samples.add((_start, 0));
  }

  final String what;
  final int total;
  final void Function(String line) write;
  final Duration every;
  final DateTime Function() _now;

  late final DateTime _start;
  late DateTime _last;
  final _samples = <(DateTime, int)>[];
  double _bestRate = 0;
  var _warned = false;

  static const _window = Duration(minutes: 1);

  void update(int done) {
    final now = _now();
    _samples.add((now, done));
    while (_samples.length > 2 && now.difference(_samples[1].$1) >= _window) {
      _samples.removeAt(0);
    }
    if (now.difference(_last) < every || done >= total) {
      return;
    }
    _last = now;
    final (since, doneThen) = _samples.first;
    final seconds = now.difference(since).inMilliseconds / 1000;
    final rate = seconds == 0 ? 0.0 : (done - doneThen) / seconds;
    final fullWindow = now.difference(since) >= _window * 0.9;
    if (fullWindow && rate > _bestRate) {
      _bestRate = rate;
    }
    final left = rate == 0 ? '?' : _duration((total - done) / rate);
    write(
      '$what: $done/$total (${(100 * done / total).toStringAsFixed(0)} %), '
      '${rate.toStringAsFixed(1)}/s, $left left',
    );
    if (fullWindow && !_warned && rate < _bestRate * 2 / 3) {
      _warned = true;
      write(
        '$what: the rate fell from ${_bestRate.toStringAsFixed(1)}/s to '
        '${rate.toStringAsFixed(1)}/s: the computer is throttling or busy',
      );
    }
  }

  /// How long the run took, for its report.
  Duration get elapsed => _now().difference(_start);
}

String _duration(double seconds) {
  final whole = seconds.round();
  if (whole < 60) {
    return '${whole}s';
  }
  final minutes = whole ~/ 60;
  return minutes < 60
      ? '${minutes}m ${whole % 60}s'
      : '${minutes ~/ 60}h ${minutes % 60}m';
}

/// [duration] as a report says it: «1 min 5 s», «42 s».
String spoken(Duration duration) {
  final seconds = duration.inSeconds;
  return seconds < 60
      ? '$seconds s'
      : seconds < 3600
      ? '${seconds ~/ 60} min ${seconds % 60} s'
      : '${seconds ~/ 3600} h ${seconds % 3600 ~/ 60} min';
}
