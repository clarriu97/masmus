import 'dart:math';
import 'dart:typed_data';

import '../game/cards.dart';
import '../game/event.dart';
import '../game/hand_value.dart';
import '../game/rules.dart';
import '../game/senas.dart';
import '../game/table.dart';
import 'bot.dart';

/// What a seat can work out about the other hands from what it sees: the
/// cards that aren't in its hand, who has said they have pares or juego
/// this hand, and who cut the mus. Estimates deal the other hands at random
/// from the unseen cards, keeping only deals that agree with those
/// declarations and, mostly, giving whoever cut a hand worth cutting with.
///
/// Cards are dealt as indices into [spanishDeck] and hands are valued from
/// [_HandTables], but every deal draws the same numbers from the [Random] in
/// the same order as shuffling lists of cards and valuing each hand with
/// [HandValue] would: the estimates, and so the bots' decisions, are those.
final class Knowledge {
  /// How often a hand that doesn't look worth cutting is kept for whoever
  /// cut: a cut can be a bluff. The mano cuts looser, since ties are its.
  static const cutBluff = 0.25;
  static const manoCutBluff = 0.5;

  /// [senas]: whether it reads what the partner told with its señas.
  Knowledge.of(SeatView view, {bool senas = true})
    : seat = view.seat,
      mano = view.mano,
      rules = view.rules,
      cards = view.cards,
      unseen = [
        for (final card in spanishDeck)
          if (!view.cards.contains(card)) card,
      ],
      declared = {
        for (final event in view.log.whereType<Declared>())
          (event.seat, event.lance): event.has,
      },
      cutter = view.log.whereType<NoHayMusSaid>().firstOrNull?.seat,
      partnerSenas = senas ? view.partnerSenas : null,
      senaMoment = view.senaMoment,
      _tables = _HandTables.of(view.rules.kings) {
    for (final (i, card) in unseen.indexed) {
      _unseen[i] = deckIndex(card);
    }
    for (final (i, card) in cards.indexed) {
      _mine[i] = deckIndex(card);
    }
    for (final MapEntry(key: (other, lance), value: has) in declared.entries) {
      final declaredIn = switch (lance) {
        Lance.pares => _declaredPares,
        Lance.juego => _declaredJuego,
        _ => null,
      };
      declaredIn?[other] = has ? 1 : 0;
    }
    final told = partnerSenas;
    if (told != null) {
      _partnerSenas = _HandTables.senaBits(told);
      _senaMoment = _HandTables.momentIndex(senaMoment);
    }
  }

  final int seat;
  final int mano;
  final Rules rules;
  final List<PlayingCard> cards;
  final List<PlayingCard> unseen;
  final Map<(int, Lance), bool> declared;

  /// Who said «no hay mus» this hand, if anyone has.
  final int? cutter;

  /// What the partner told with its señas, if it has made them: its hand is
  /// dealt only among those that make the same ones.
  final List<Sena>? partnerSenas;
  final SenaMoment senaMoment;

  final _HandTables _tables;
  late final _unseen = Int32List(unseen.length);
  final _mine = Int32List(4);

  /// What each seat declared at pares and juego: 1 has, 0 hasn't, -1 not
  /// declared.
  final _declaredPares = Int32List(4)..fillRange(0, 4, -1);
  final _declaredJuego = Int32List(4)..fillRange(0, 4, -1);
  int? _partnerSenas;
  var _senaMoment = 0;

  /// The unseen cards as they are being dealt: each seat's hand is the four
  /// cards from its [_dealtAt].
  late final _left = Int32List(unseen.length);
  final _dealtAt = Int32List(4);

  /// The table key of each seat's hand in the deal being judged.
  final _keys = Int32List(4);
  final _drawn = Int32List(4);

  int get partner => (seat + 2) % 4;

  int get team => teamOf(seat);

  /// A rival cut the mus: they are pleased with their cards.
  bool get rivalCut => cutter != null && teamOf(cutter!) != team;

  /// Hands for the three other seats from the unseen cards, each dealt again
  /// until it agrees with what the table knows of it (after [tries] deals it
  /// is kept anyway). The partner goes first when its señas say what it
  /// holds, so the others can't take those cards.
  Map<int, List<PlayingCard>> sampleOthers(Random random, {int tries = 100}) {
    final order = _dealOthers(random, tries);
    return {
      for (final other in order)
        other: [
          for (var i = 0; i < 4; i++) spanishDeck[_left[_dealtAt[other] + i]],
        ],
    };
  }

  /// Deals the other seats into [_left] and their keys into [_keys], and
  /// returns the order they were dealt in.
  List<int> _dealOthers(Random random, int tries) {
    _left.setAll(0, _unseen);
    final known = _partnerSenas != null;
    final order = [
      if (known) partner,
      for (final other in seats)
        if (other != seat && !(known && other == partner)) other,
    ];
    var start = 0;
    for (final other in order) {
      _dealtAt[other] = start;
      _keys[other] = _deal(
        other,
        start,
        random,
        other == partner && known ? tries * 4 : tries,
      );
      start += 4;
    }
    _keys[seat] = _tables.keyOf(_mine, 0);
    return order;
  }

  /// Shuffles the cards left from [start] on as `List.shuffle` would, until
  /// the first four agree with what the table knows of [other], and returns
  /// their key.
  int _deal(int other, int start, Random random, int tries) {
    var key = 0;
    for (var attempt = 0; attempt < tries; attempt++) {
      for (var length = _left.length - start; length > 1;) {
        final pos = start + random.nextInt(length);
        length -= 1;
        final last = start + length;
        final swap = _left[last];
        _left[last] = _left[pos];
        _left[pos] = swap;
      }
      key = _tables.keyOf(_left, start);
      if (_agrees(other, key) &&
          (other != partner || _matchesSenas(key)) &&
          (other != cutter ||
              _tables.cutWorthy[key] == 1 ||
              random.nextDouble() <
                  (other == mano ? manoCutBluff : cutBluff))) {
        break;
      }
    }
    return key;
  }

  bool _matchesSenas(int key) {
    final told = _partnerSenas;
    return told == null || _tables.senas(key, _senaMoment) == told;
  }

  bool _agrees(int other, int key) {
    final pares = _declaredPares[other];
    final juego = _declaredJuego[other];
    return (pares < 0 || pares == _tables.hasPares[key]) &&
        (juego < 0 || juego == _tables.hasJuego[key]);
  }

  /// How often this seat's team wins [lance] with [cards], over [samples]
  /// deals of the other hands. Only players who can play the lance count;
  /// the [partner]'s hand only when it still counts.
  double winChance(
    Lance lance,
    Random random, {
    int samples = 60,
    bool partner = true,
  }) {
    final left = partner ? -1 : this.partner;
    var wins = 0;
    for (var i = 0; i < samples; i++) {
      _dealOthers(random, 100);
      if (_bestTeam(lance, without: left) == team) {
        wins++;
      }
    }
    return wins / samples;
  }

  /// Orders of the unseen cards for [advantageAfterDrawing], each shuffled
  /// from the unseen cards in deck order.
  List<Int32List> drawOrders(Random random, int count) => [
    for (var i = 0; i < count; i++)
      _shuffled(Int32List.fromList(_unseen), random),
  ];

  static Int32List _shuffled(Int32List order, Random random) {
    for (var length = order.length; length > 1;) {
      final pos = random.nextInt(length);
      length -= 1;
      final swap = order[length];
      order[length] = order[pos];
      order[pos] = swap;
    }
    return order;
  }

  /// [advantage] after throwing away all but [keep] and drawing. The señas
  /// are not read here: the partner is about to change its cards too. Each of
  /// [deals] is an order of the unseen cards ([drawOrders]): the other hands
  /// first, then the draw, so that every discard is judged on the same deals.
  double advantageAfterDrawing(List<PlayingCard> keep, List<Int32List> deals) {
    for (final (i, card) in keep.indexed) {
      _drawn[i] = deckIndex(card);
    }
    final drawing = 4 - keep.length;
    var total = 0;
    for (final deal in deals) {
      var next = 0;
      for (final other in seats) {
        if (other != seat) {
          _keys[other] = _tables.keyOf(deal, next);
          next += 4;
        }
      }
      for (var i = 0; i < drawing; i++) {
        _drawn[keep.length + i] = deal[next + i];
      }
      _keys[seat] = _tables.keyOf(_drawn, 0);
      total += _pointsAhead();
    }
    return total / deals.length;
  }

  /// This seat's team's points minus the rivals' if every lance went en
  /// paso: a measure of how good its hand is, averaged over [samples] deals.
  double advantage(Random random, {int samples = 40}) {
    var total = 0;
    for (var i = 0; i < samples; i++) {
      _dealOthers(random, 100);
      total += _pointsAhead();
    }
    return total / samples;
  }

  /// [enPasoPoints] of the deal in [_keys], ours minus theirs.
  int _pointsAhead() {
    final points = [0, 0];
    for (final lance in [Lance.grande, Lance.chica]) {
      points[_bestTeam(lance)]++;
    }
    final pares = _bestTeam(Lance.pares);
    if (pares >= 0) {
      points[pares] +=
          _tables.paresTantos[_keys[pares]] +
          _tables.paresTantos[_keys[pares + 2]];
    }
    final juego = _bestTeam(Lance.juego);
    if (juego >= 0) {
      points[juego] +=
          _tables.juegoTantos[_keys[juego]] +
          _tables.juegoTantos[_keys[juego + 2]];
    } else {
      points[_bestTeam(Lance.punto)]++;
    }
    return points[team] - points[1 - team];
  }

  /// [bestTeam] of the deal in [_keys], leaving out the seat [without]; -1
  /// when nobody can play [lance].
  int _bestTeam(Lance lance, {int without = -1}) {
    final strength = _tables.strength[lance]!;
    final plays = switch (lance) {
      Lance.pares => _tables.hasPares,
      Lance.juego => _tables.hasJuego,
      _ => null,
    };
    var best = -1;
    var bestStrength = 0;
    for (var i = 0; i < 4; i++) {
      final other = (mano + i) % 4;
      final key = _keys[other];
      if (other == without || (plays != null && plays[key] == 0)) {
        continue;
      }
      if (best < 0 || strength[key] > bestStrength) {
        best = other;
        bestStrength = strength[key];
      }
    }
    return best < 0 ? -1 : teamOf(best);
  }
}

/// The index of [card] in [spanishDeck].
int deckIndex(PlayingCard card) =>
    card.suit.index * cardNumbers.length + cardNumbers.indexOf(card.number);

/// What a hand is worth in every lance, by the key of its four effective
/// ranks, built once per [Kings] from [HandValue], [compareHands] and
/// [senasFor] themselves.
final class _HandTables {
  _HandTables(Kings kings) {
    for (var card = 0; card < spanishDeck.length; card++) {
      _rank[card] = effectiveRank(spanishDeck[card], kings);
    }
    final ranks = {..._rank}.toList();
    final rules = Rules(kings: kings);
    for (final a in ranks) {
      for (final b in ranks) {
        for (final c in ranks) {
          for (final d in ranks) {
            final sorted = [a, b, c, d]..sort((x, y) => y - x);
            final key = _key(sorted[0], sorted[1], sorted[2], sorted[3]);
            _fill(key, sorted, rules);
          }
        }
      }
    }
  }

  static final _eight = _HandTables(Kings.eight);
  static final _four = _HandTables(Kings.four);

  static _HandTables of(Kings kings) => switch (kings) {
    Kings.eight => _eight,
    Kings.four => _four,
  };

  static const _base = 13;
  static const _size = _base * _base * _base * _base;

  static int _key(int a, int b, int c, int d) =>
      ((a * _base + b) * _base + c) * _base + d;

  static int senaBits(List<Sena> senas) =>
      senas.fold(0, (bits, sena) => bits | 1 << sena.index);

  static int momentIndex(SenaMoment at) =>
      (at.grandeClosed ? 1 : 0) + (at.punto ? 2 : 0);

  static const _moments = [
    (grandeClosed: false, punto: false),
    (grandeClosed: true, punto: false),
    (grandeClosed: false, punto: true),
    (grandeClosed: true, punto: true),
  ];

  final _rank = Int32List(40);

  /// Higher is better in each lance; compared only between hands that can
  /// play it.
  final strength = {for (final lance in Lance.values) lance: Int32List(_size)};
  final hasPares = Uint8List(_size);
  final hasJuego = Uint8List(_size);
  final paresTantos = Int32List(_size);
  final juegoTantos = Int32List(_size);
  final cutWorthy = Uint8List(_size);
  final _senas = Int32List(_moments.length * _size);

  int senas(int key, int moment) => _senas[moment * _size + key];

  void _fill(int key, List<int> ranks, Rules rules) {
    final value = HandValue([
      for (final (i, rank) in ranks.indexed) PlayingCard(Suit.values[i], rank),
    ], rules);
    final [r0, r1, r2, r3] = value.ranks;
    final pares = value.paresRanks;
    strength[Lance.grande]![key] = _key(r0, r1, r2, r3);
    strength[Lance.chica]![key] = -_key(r3, r2, r1, r0);
    strength[Lance.pares]![key] = value.hasPares
        ? (value.pares.index * _base + pares.first) * _base +
              (pares.length > 1 ? pares[1] : 0)
        : 0;
    strength[Lance.juego]![key] = value.hasJuego
        ? juegoOrder.length - juegoOrder.indexOf(value.points)
        : 0;
    strength[Lance.punto]![key] = value.points;
    hasPares[key] = value.hasPares ? 1 : 0;
    hasJuego[key] = value.hasJuego ? 1 : 0;
    paresTantos[key] = value.paresTantos;
    juegoTantos[key] = value.juegoTantos;
    cutWorthy[key] = worthCutting(value) ? 1 : 0;
    for (final (moment, at) in _moments.indexed) {
      _senas[moment * _size + key] = senaBits(senasFor(value, at));
    }
  }

  /// The key of the four cards of [hand] from [from].
  int keyOf(List<int> hand, int from) {
    var a = _rank[hand[from]];
    var b = _rank[hand[from + 1]];
    var c = _rank[hand[from + 2]];
    var d = _rank[hand[from + 3]];
    int swap;
    if (a < b) {
      swap = a;
      a = b;
      b = swap;
    }
    if (c < d) {
      swap = c;
      c = d;
      d = swap;
    }
    if (a < c) {
      swap = a;
      a = c;
      c = swap;
    }
    if (b < d) {
      swap = b;
      b = d;
      d = swap;
    }
    if (b < c) {
      swap = b;
      b = c;
      c = swap;
    }
    return _key(a, b, c, d);
  }
}

/// Whether [value] is a hand players cut the mus with: medias or duples,
/// a pair of kings or of aces, la 31, or pares and juego together.
bool worthCutting(HandValue value) =>
    value.pares == ParesKind.medias ||
    value.pares == ParesKind.duples ||
    (value.pares == ParesKind.par &&
        (value.paresRanks.first == 12 || value.paresRanks.first == 1)) ||
    value.points == 31 ||
    (value.hasPares && value.hasJuego);

/// The team with the best hand for [lance] among the seats at the [table]
/// that can play it, ties going to whoever speaks first (R-LAN-7); null
/// when nobody can.
int? bestTeam(Lance lance, Map<int, HandValue> table, int mano) {
  int? best;
  for (final seat in speakingOrder(mano)) {
    final value = table[seat];
    if (value == null) {
      continue;
    }
    final plays = switch (lance) {
      Lance.pares => value.hasPares,
      Lance.juego => value.hasJuego,
      _ => true,
    };
    if (plays &&
        (best == null || compareHands(lance, value, table[best]!) > 0)) {
      best = seat;
    }
  }
  return best == null ? null : teamOf(best);
}

/// What each team would score if nobody bet (R-REC-2 to R-REC-5).
List<int> enPasoPoints(Map<int, HandValue> table, int mano) {
  final points = [0, 0];
  for (final lance in [Lance.grande, Lance.chica]) {
    points[bestTeam(lance, table, mano)!]++;
  }
  final pares = bestTeam(Lance.pares, table, mano);
  if (pares != null) {
    points[pares] += _teamTantos(table, pares, (value) => value.paresTantos);
  }
  final juego = bestTeam(Lance.juego, table, mano);
  if (juego != null) {
    points[juego] += _teamTantos(table, juego, (value) => value.juegoTantos);
  } else {
    points[bestTeam(Lance.punto, table, mano)!]++;
  }
  return points;
}

int _teamTantos(
  Map<int, HandValue> table,
  int team,
  int Function(HandValue) tantos,
) => table.entries
    .where((entry) => teamOf(entry.key) == team)
    .fold(0, (sum, entry) => sum + tantos(entry.value));
