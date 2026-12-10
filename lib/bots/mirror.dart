import 'dart:collection';
import 'dart:math';

import '../game/event.dart';
import '../game/hand_value.dart';
import '../game/match.dart';
import '../game/move.dart';
import '../game/outcome.dart';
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

/// Where the tantos of a lance come from at the count (R-REC-2 to R-REC-5).
enum TantoSource {
  enPaso('En paso'),
  querido('Querido'),
  noQuiero('«No quiero»'),
  combinations('Pares, juego, punto');

  const TantoSource(this.label);

  final String label;
}

/// Who opens a lance: the first to speak, or the last once everyone else
/// passed.
enum Opener {
  first('First to speak'),
  last('Last, after pasos');

  const Opener(this.label);

  final String label;
}

/// How a bot plays a match against itself: hands per match and how matches
/// end; órdagos thrown, answered and accepted by [LeadBand], the lances each
/// band opened with an envite or an órdago, and the band of whoever threw
/// the órdago that ended a match; and where the tantos come from: in every
/// hand counted without an accepted órdago, the tantos of each lance by
/// [TantoSource], with the envites, raises and rounds of mus of every hand;
/// and the turns to open a lance of each [Opener], with the envites and
/// órdagos said in them and the bluffs among those; and the envites that
/// open a lance by their amount: how many, the bluffs among them, how many
/// were accepted and the tantos those were worth.
final class MirrorTally {
  var matches = 0;
  var hands = 0;
  final ends = List.filled(MatchEnd.values.length, 0);
  final thrown = List.filled(LeadBand.values.length, 0);
  final answered = List.filled(LeadBand.values.length, 0);
  final accepted = List.filled(LeadBand.values.length, 0);
  final opened = List.filled(LeadBand.values.length, 0);
  final openedEnvite = List.filled(LeadBand.values.length, 0);
  final openedOrdago = List.filled(LeadBand.values.length, 0);
  final endingOrdago = List.filled(LeadBand.values.length, 0);

  /// Matches by their number of hands.
  final lengths = SplayTreeMap<int, int>();

  /// Hands counted without an accepted órdago, and the tantos both pairs
  /// scored in them, «no quiero» included.
  var countedHands = 0;
  var scored = 0;

  /// The tantos of [countedHands], by lance and [TantoSource].
  final tantos = [
    for (final _ in Lance.values) List.filled(TantoSource.values.length, 0),
  ];

  /// Envites that open a lance and raises over them, by lance, in every hand.
  final envites = List.filled(Lance.values.length, 0);
  final raises = List.filled(Lance.values.length, 0);

  /// Turns to open a lance by [Opener], the envites and órdagos said in
  /// them, and those said without the best hand at the table.
  final openings = List.filled(Opener.values.length, 0);
  final openingBets = List.filled(Opener.values.length, 0);
  final openingBluffs = List.filled(Opener.values.length, 0);

  /// Envites that open a lance, by amount: all of them, those without the
  /// best hand at the table, those accepted, and the stake of those.
  final sizes = SplayTreeMap<int, int>();
  final sizeBluffs = SplayTreeMap<int, int>();
  final sizeAccepted = SplayTreeMap<int, int>();
  final sizeAcceptedTantos = SplayTreeMap<int, int>();

  /// Rounds of discards, in every hand.
  var musRounds = 0;

  /// Matches ended by an accepted órdago that its thrower won.
  var ordagosWonByThrower = 0;

  int? _lastOrdago;

  void add(MirrorTally other) {
    matches += other.matches;
    hands += other.hands;
    for (final (mine, theirs) in [
      (ends, other.ends),
      (thrown, other.thrown),
      (answered, other.answered),
      (accepted, other.accepted),
      (opened, other.opened),
      (openedEnvite, other.openedEnvite),
      (openedOrdago, other.openedOrdago),
      (endingOrdago, other.endingOrdago),
      (envites, other.envites),
      (raises, other.raises),
      (openings, other.openings),
      (openingBets, other.openingBets),
      (openingBluffs, other.openingBluffs),
      for (final lance in Lance.values)
        (tantos[lance.index], other.tantos[lance.index]),
    ]) {
      for (var i = 0; i < mine.length; i++) {
        mine[i] += theirs[i];
      }
    }
    for (final (mine, theirs) in [
      (lengths, other.lengths),
      (sizes, other.sizes),
      (sizeBluffs, other.sizeBluffs),
      (sizeAccepted, other.sizeAccepted),
      (sizeAcceptedTantos, other.sizeAcceptedTantos),
    ]) {
      theirs.forEach((key, count) => mine[key] = (mine[key] ?? 0) + count);
    }
    countedHands += other.countedHands;
    scored += other.scored;
    musRounds += other.musRounds;
    ordagosWonByThrower += other.ordagosWonByThrower;
  }

  Map<String, Object?> toJson() => {
    'matches': matches,
    'hands': hands,
    'ends': ends,
    'thrown': thrown,
    'answered': answered,
    'accepted': accepted,
    'opened': opened,
    'openedEnvite': openedEnvite,
    'openedOrdago': openedOrdago,
    'endingOrdago': endingOrdago,
    'lengths': _intMap(lengths),
    'sizes': _intMap(sizes),
    'sizeBluffs': _intMap(sizeBluffs),
    'sizeAccepted': _intMap(sizeAccepted),
    'sizeAcceptedTantos': _intMap(sizeAcceptedTantos),
    'countedHands': countedHands,
    'scored': scored,
    'tantos': tantos,
    'envites': envites,
    'raises': raises,
    'openings': openings,
    'openingBets': openingBets,
    'openingBluffs': openingBluffs,
    'musRounds': musRounds,
    'ordagosWonByThrower': ordagosWonByThrower,
  };

  static MirrorTally fromJson(Map<String, Object?> json) {
    final tally = MirrorTally()
      ..matches = json['matches']! as int
      ..hands = json['hands']! as int
      ..countedHands = json['countedHands']! as int
      ..scored = json['scored']! as int
      ..musRounds = json['musRounds']! as int
      ..ordagosWonByThrower = json['ordagosWonByThrower']! as int;
    for (final (name, list) in [
      ('ends', tally.ends),
      ('thrown', tally.thrown),
      ('answered', tally.answered),
      ('accepted', tally.accepted),
      ('opened', tally.opened),
      ('openedEnvite', tally.openedEnvite),
      ('openedOrdago', tally.openedOrdago),
      ('endingOrdago', tally.endingOrdago),
      ('envites', tally.envites),
      ('raises', tally.raises),
      ('openings', tally.openings),
      ('openingBets', tally.openingBets),
      ('openingBluffs', tally.openingBluffs),
    ]) {
      list.setAll(0, (json[name]! as List<Object?>).cast<int>());
    }
    for (final (lance, sources) in (json['tantos']! as List<Object?>).indexed) {
      tally.tantos[lance].setAll(0, (sources! as List<Object?>).cast<int>());
    }
    for (final (name, map) in [
      ('lengths', tally.lengths),
      ('sizes', tally.sizes),
      ('sizeBluffs', tally.sizeBluffs),
      ('sizeAccepted', tally.sizeAccepted),
      ('sizeAcceptedTantos', tally.sizeAcceptedTantos),
    ]) {
      (json[name]! as Map<String, Object?>).forEach(
        (key, count) => map[int.parse(key)] = count! as int,
      );
    }
    return tally;
  }

  static Map<String, int> _intMap(Map<int, int> map) => {
    for (final MapEntry(:key, :value) in map.entries) '$key': value,
  };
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
    var hands = 0;
    playMatch(
      match,
      [
        for (final seat in seats)
          _Watched(bot(seatRandom(seed + i, seat)), tally),
      ],
      onHand: (hand) {
        tally.hands++;
        hands++;
        end = hand.end ?? end;
        _tallyHand(tally, hand);
      },
    );
    tally
      ..matches += 1
      ..ends[end.index] += 1
      ..lengths[hands] = (tally.lengths[hands] ?? 0) + 1;
    if (end == MatchEnd.ordago) {
      tally.endingOrdago[tally._lastOrdago!]++;
    }
  }
  return tally;
}

/// Adds the hand that [match] holds, finished, to the breakdown of [tally].
void _tallyHand(MirrorTally tally, MatchState match) {
  final hand = match.hand;
  Lance? lance;
  var speakers = 0;
  var pasos = 0;
  var bet = false;
  var envitesInLance = 0;
  var discards = 0;
  final openedWith = <Lance, int>{};
  void opens(int seat) {
    final opener = pasos == 0
        ? Opener.first
        : pasos == speakers - 1
        ? Opener.last
        : null;
    if (!bet && opener != null) {
      tally.openingBets[opener.index]++;
      if (!hasBest(hand, lance!, teamOf(seat))) {
        tally.openingBluffs[opener.index]++;
      }
    }
    bet = true;
  }

  for (final event in hand.log) {
    switch (event) {
      case LanceStarted(lance: final started, :final seats):
        lance = started;
        speakers = seats.length;
        pasos = 0;
        bet = false;
        envitesInLance = 0;
        tally.openings[Opener.first.index]++;
      case PasoSaid():
        pasos++;
        if (pasos == speakers - 1) {
          tally.openings[Opener.last.index]++;
        }
      case EnvidoSaid(:final seat, :final amount):
        if (envitesInLance == 0) {
          openedWith[lance!] = amount;
          tally.sizes[amount] = (tally.sizes[amount] ?? 0) + 1;
          if (!hasBest(hand, lance, teamOf(seat))) {
            tally.sizeBluffs[amount] = (tally.sizeBluffs[amount] ?? 0) + 1;
          }
        }
        (envitesInLance == 0 ? tally.envites : tally.raises)[lance!.index]++;
        envitesInLance++;
        opens(seat);
      case OrdagoSaid(:final seat):
        opens(seat);
      case Discarded():
        discards++;
      default:
    }
  }
  tally.musRounds += discards ~/ seats.length;
  for (final outcome in hand.outcomes) {
    final amount = openedWith[outcome.lance];
    if (outcome is Querido && amount != null) {
      tally
        ..sizeAccepted[amount] = (tally.sizeAccepted[amount] ?? 0) + 1
        ..sizeAcceptedTantos[amount] =
            (tally.sizeAcceptedTantos[amount] ?? 0) + outcome.stake;
    }
  }
  final count = match.count;
  if (count == null) {
    return;
  }
  if (hand.outcomes.lastOrNull is OrdagoQuerido) {
    final thrower = hand.log.whereType<OrdagoSaid>().last.seat;
    if (count.winner == teamOf(thrower)) {
      tally.ordagosWonByThrower++;
    }
    return;
  }
  tally
    ..countedHands += 1
    ..scored += [
      for (final team in [0, 1]) count.after[team] - match.score[team],
    ].fold(0, (sum, n) => sum + n);
  for (final lance in count.lances) {
    final sources = tally.tantos[lance.outcome.lance.index];
    sources[TantoSource.noQuiero.index] += lance.paidAtOnce;
    if (lance.counted) {
      final staked = lance.outcome is Querido
          ? TantoSource.querido
          : TantoSource.enPaso;
      sources[staked.index] += lance.stake;
      sources[TantoSource.combinations.index] += lance.combinations;
    }
  }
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
      _tally._lastOrdago = band;
    }
    if (view.envite == null && view.lance != null) {
      _tally.opened[band]++;
      if (move is Envido) {
        _tally.openedEnvite[band]++;
      } else if (move is Ordago) {
        _tally.openedOrdago[band]++;
      }
    }
    return move;
  }
}
