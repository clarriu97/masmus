import 'dart:math';

import '../game/match.dart';
import '../game/move.dart';
import '../game/rules.dart';
import '../game/table.dart';
import 'arena.dart';
import 'bot.dart';

/// Where a pair stands when it acts: once some pair is within 10 of the
/// target, by its lead; before that, [early].
enum LeadBand {
  farBehind('≤ −15'),
  behind('−14…−5'),
  level('−4…4'),
  ahead('5…14'),
  farAhead('≥ 15'),
  early('both below target − 10');

  const LeadBand(this.label);

  final String label;

  static LeadBand of(int us, int them, int target) {
    if (max(us, them) < target - 10) {
      return early;
    }
    final lead = us - them;
    return lead <= -15
        ? farBehind
        : lead <= -5
        ? behind
        : lead <= 4
        ? level
        : lead <= 14
        ? ahead
        : farAhead;
  }
}

/// How a bot plays the end of a match against itself: hands per match, how
/// matches end, and órdagos thrown, answered and accepted by [LeadBand].
final class MirrorTally {
  var matches = 0;
  var hands = 0;
  final ends = List.filled(MatchEnd.values.length, 0);
  final thrown = List.filled(LeadBand.values.length, 0);
  final answered = List.filled(LeadBand.values.length, 0);
  final accepted = List.filled(LeadBand.values.length, 0);

  void add(MirrorTally other) {
    matches += other.matches;
    hands += other.hands;
    for (final (mine, theirs) in [
      (ends, other.ends),
      (thrown, other.thrown),
      (answered, other.answered),
      (accepted, other.accepted),
    ]) {
      for (var i = 0; i < mine.length; i++) {
        mine[i] += theirs[i];
      }
    }
  }

  Map<String, Object?> toJson() => {
    'matches': matches,
    'hands': hands,
    'ends': ends,
    'thrown': thrown,
    'answered': answered,
    'accepted': accepted,
  };

  static MirrorTally fromJson(Map<String, Object?> json) {
    final tally = MirrorTally()
      ..matches = json['matches']! as int
      ..hands = json['hands']! as int;
    for (final (name, list) in [
      ('ends', tally.ends),
      ('thrown', tally.thrown),
      ('answered', tally.answered),
      ('accepted', tally.accepted),
    ]) {
      list.setAll(0, (json[name]! as List<Object?>).cast<int>());
    }
    return tally;
  }
}

/// Plays [matches] juegos with [bot] in all four seats, seeded from [seed]
/// on, and tallies them. Each seat draws from its own stream, as in the
/// arena: a mirror match is the arena's match of [bot] against itself.
MirrorTally playMirror({
  required BotFactory bot,
  required int matches,
  int seed = 0,
  Rules rules = const Rules(),
}) {
  final tally = MirrorTally();
  for (var i = 0; i < matches; i++) {
    final match = MatchState.start(seed: seed + i, rules: rules);
    var end = MatchEnd.count;
    playMatch(
      match,
      [
        for (final seat in seats)
          _Watched(bot(seatRandom(seed + i, seat)), tally),
      ],
      onHand: (hand) {
        tally.hands++;
        end = hand.end ?? end;
      },
    );
    tally
      ..matches += 1
      ..ends[end.index] += 1;
  }
  return tally;
}

final class _Watched implements Bot {
  _Watched(this._bot, this._tally);

  final Bot _bot;
  final MirrorTally _tally;

  @override
  Move choose(SeatView view) {
    final move = _bot.choose(view);
    final team = teamOf(view.seat);
    final band = LeadBand.of(
      view.score[team],
      view.score[1 - team],
      view.rules.target,
    ).index;
    if (view.envite?.ordago ?? false) {
      _tally.answered[band]++;
      if (move is Quiero) {
        _tally.accepted[band]++;
      }
    } else if (move is Ordago) {
      _tally.thrown[band]++;
    }
    return move;
  }
}
