import 'dart:math';
import 'dart:typed_data';

import '../game/cards.dart';
import '../game/event.dart';
import '../game/hand_state.dart';
import '../game/hand_value.dart';
import '../game/move.dart';
import '../game/table.dart';
import 'bot.dart';
import 'estimate.dart';
import 'heuristic_bot.dart';
import 'match_chance.dart';

/// Decides from estimates instead of rules of thumb: deals the hands it
/// can't see at random, agreeing with what the table has said, and plays
/// what does best on average.
final class StrategicBot implements Bot {
  StrategicBot(this.personality, this._random, {this.readsSenas = true});

  /// Reads what its partner tells with its señas. Off only to measure what
  /// they are worth.
  final bool readsSenas;

  /// The advantage, in points en paso, that makes a hand worth playing as it
  /// is. The mano, who wins ties, needs a little less. The partner's señas
  /// are not read here: its good cards stay through the mus, so cutting
  /// depends on what this seat's own cards are worth.
  static const cutAt = 0.0;
  static const manoBonus = 0.4;

  /// The bold cut with less, the careful ask for mus with more: the
  /// advantage moves by this much per unit of boldness from the middle.
  static const cutDaring = 1.5;

  /// How much a rival's envite says about their hand: the chance of winning
  /// is discounted by this much for every envite of theirs in the lance.
  /// Measured against the bot before on the same deals: 0.18 won the most
  /// (#157); once the estimates read the pasos before (#138), the bots open
  /// more, and 0.24 keeps matches as long without losing strength.
  static const betSignal = 0.24;

  /// A bigger envite says more: each doubling over the minimum takes this
  /// much more off the read. 0.06 lost least against every way of sizing
  /// measured; more folds to big bluffs, less pays big envites made only
  /// with good cards (#141).
  static const sizeSignal = 0.06;

  /// What a rival's envite of [amount] takes off the chance of winning.
  static double envitedSignal(int amount) =>
      betSignal + sizeSignal * log(amount / minEnvido) / ln2;

  /// The chance of winning a lance that makes accepting an envite of
  /// [stake] as good as refusing it, when refusing pays [noQuiero] and the
  /// winner adds [tantos] of combinations at the count.
  static double breakEven({
    required int stake,
    required int noQuiero,
    required double tantos,
  }) => (stake - noQuiero) / (2 * stake + tantos);

  /// A raise over this bot's own envite says more than an envite: the rival
  /// heard it and went further. Its read is discounted by this much more.
  static const raiseSignal = 0.1;

  /// Whatever the odds, nobody pays to see with less than this read: an
  /// envite with this at the most, and a raise over our own envite with
  /// [raisedFloor]. Below it, refuse, or a bluffer may raise again.
  static const callFloor = 0.3;
  static const raisedFloor = 0.4;

  /// A partner's envite in the lance says its hand is good: the read goes up
  /// by this much for each, unless its señas already told.
  static const partnerSignal = 0.1;

  /// Whoever speaks after others passed bluffs more: those who passed seldom
  /// hold enough to call. The bluff chance is multiplied by one plus the
  /// pasos said before in the lance, never above [bluffCap], so a rival who
  /// always calls doesn't beat the bluffers (#140).
  static const bluffCap = 0.35;

  /// Now and then an envite opens with [bigEnvite] instead of 2: with
  /// probability [bigEnviteShare] when the read is at least [bigEnviteRead],
  /// and as often when it is a bluff, so the size tells nothing. Raises stay
  /// 2. Envites of 10 and more often ones made matches shorter (#141).
  static const bigEnvite = 5;
  static const bigEnviteShare = 0.1;
  static const bigEnviteRead = 0.9;

  /// With the partner still to answer, a bot accepts only when it is clear,
  /// and otherwise leaves the decision to it: [clearAccept] for an envite,
  /// a read [clearOrdago] above the chance of winning the match by refusing
  /// for an órdago.
  static const clearAccept = 0.6;
  static const clearOrdago = 0.1;

  /// An órdago from a pair with something to lose comes with a strong hand:
  /// the read of whoever answers it drops by this much. A pair
  /// [inDesperation] throws it with far less, and its órdago says nothing.
  static const ordagoSignal = 0.3;

  /// Envites a team says at most in a lance: the first and one raise.
  /// After that it only accepts, refuses or goes to órdago.
  static const maxEnvites = 2;

  /// A pair whose chance of winning the juego is at least [leaderAt] leads:
  /// it stakes the match on an órdago only with a lance read [leaderMargin]
  /// above that chance, and the bold a little less ([leaderDaring] per unit
  /// of boldness from the middle).
  static const leaderAt = 0.7;
  static const leaderMargin = 0.05;
  static const leaderDaring = 0.1;

  /// A pair whose chance of winning the juego is below [trailingAt], with
  /// the rivals within 10 of the target, is in desperation: small envites
  /// only feed the rivals, so it stakes the match on an órdago with a lance
  /// read [trailingMargin] above that chance, the bold with less.
  static const trailingAt = 0.3;
  static const trailingMargin = 0.2;

  /// The lance read a pair in desperation needs to open with an órdago,
  /// with [matchChance] of winning the juego.
  static double trailingOrdagoBar(double matchChance, double boldness) =>
      matchChance + trailingMargin - 0.15 * boldness;

  /// Whether a pair at [us] against [them], mano of the next hand or not
  /// ([nextMano]), is in desperation: its chance of winning the juego below
  /// [trailingAt], with the rivals within 10 of the target.
  static bool inDesperation({
    required int us,
    required int them,
    required int target,
    required bool nextMano,
  }) =>
      matchChance(us, them, target, mano: nextMano) < trailingAt &&
      them >= target - 10;

  /// The lance read a leading pair needs to open with an órdago, with
  /// [matchChance] of winning the juego: never less than anyone near the end
  /// needs, more the surer the juego is.
  static double leaderOrdagoBar(double matchChance, double boldness) => max(
    0.95 - boldness * 0.15,
    matchChance + leaderMargin - leaderDaring * (boldness - 0.5),
  );

  /// Whether a bot opening a lance with read [chance] stakes the match on an
  /// órdago, its pair at [us] against [them] and mano of the next hand or
  /// not ([nextMano]). A leading pair, judged by [matchChance] from where the
  /// match goes on after this hand, needs [leaderOrdagoBar]; anyone else
  /// throws it near the end with a strong lance, or in desperation with
  /// [trailingOrdagoBar].
  static bool opensWithOrdago({
    required double chance,
    required int us,
    required int them,
    required int target,
    required bool nextMano,
    required double boldness,
  }) {
    final juego = matchChance(us, them, target, mano: nextMano);
    if (juego >= leaderAt) {
      return us >= target - 10 && chance >= leaderOrdagoBar(juego, boldness);
    }
    final strongNearTheEnd =
        max(us, them) >= target - 10 && chance >= 0.95 - boldness * 0.15;
    final desperate =
        inDesperation(us: us, them: them, target: target, nextMano: nextMano) &&
        chance >= trailingOrdagoBar(juego, boldness);
    return strongNearTheEnd || desperate;
  }

  /// Every way of discarding is tried on [screenDeals] deals; the best
  /// [finalists] are tried again on [finalDeals] more before choosing.
  static const screenDeals = 60;
  static const finalists = 3;
  static const finalDeals = 400;

  final Personality personality;
  final Random _random;

  @override
  Move choose(SeatView view) {
    final knowledge = Knowledge.of(view, senas: readsSenas);
    if (view.legal.contains(MoveKind.mus)) {
      final bonus = view.mano == view.seat ? manoBonus : 0;
      final daring = (personality.boldness - 0.5) * cutDaring;
      final advantage = Knowledge.of(view, senas: false).advantage(_random);
      return advantage + bonus + daring >= cutAt
          ? const NoHayMus()
          : const Mus();
    }
    if (view.legal.contains(MoveKind.discard)) {
      return Discard(_bestDiscard(knowledge));
    }
    final lance = view.lance!;
    final (:chance, :tantos) = knowledge.odds(
      lance,
      _random,
      samples: 80,
      partner: !_partnerRefused(view),
    );
    final envite = view.envite;
    return envite == null
        ? _open(view, lance, chance)
        : _answer(view, chance, tantos, envite);
  }

  /// Bluffing into rivals who cut the mus rarely works: they like their
  /// cards. The careful personalities hold back the most.
  double _againstACut(SeatView view) =>
      Knowledge.of(view).rivalCut ? 1 - (1 - personality.bluffing) * 0.7 : 1;

  /// Nobody has bet yet in this lance.
  Move _open(SeatView view, Lance lance, double chance) {
    final boldness = personality.boldness;
    final team = teamOf(view.seat);
    if (opensWithOrdago(
      chance: chance,
      us: view.score[team],
      them: view.score[1 - team],
      target: view.rules.target,
      nextMano: teamOf(view.mano) != team,
      boldness: boldness,
    )) {
      return const Ordago();
    }
    if (_theirNoQuieroWins(view)) {
      return const Envido(minEnvido);
    }
    if (chance >= 0.64 - boldness * 0.1) {
      return Envido(_sized(sizes: chance >= bigEnviteRead));
    }
    final bluffs =
        chance < 0.35 &&
        _random.nextDouble() <
            min(
              bluffCap,
              personality.bluffing *
                  0.22 *
                  _againstACut(view) *
                  (1 + _pasosBefore(view)),
            );
    return bluffs ? Envido(_sized(sizes: true)) : const Paso();
  }

  /// The amount of an opening envite: [bigEnvite] now and then when it
  /// [sizes], otherwise 2.
  int _sized({required bool sizes}) =>
      sizes && _random.nextDouble() < bigEnviteShare ? bigEnvite : minEnvido;

  int _pasosBefore(SeatView view) {
    final start = view.log.lastIndexWhere((event) => event is LanceStarted);
    return view.log.skip(start + 1).whereType<PasoSaid>().length;
  }

  /// A «no quiero» to an opening envite pays 1 at once (R-ENV-6): one
  /// tanto short of the target, it wins the match (R-FIN-2).
  bool _theirNoQuieroWins(SeatView view) =>
      view.score[teamOf(view.seat)] + 1 >= view.rules.target;

  Move _answer(SeatView view, double chance, double tantos, Envite envite) {
    final envites = _envitesInLance(view);
    final team = teamOf(view.seat);
    final theirEnvites = [
      for (final (seat, amount) in envites)
        if (teamOf(seat) != team) amount,
    ];
    final theirs = theirEnvites.length;
    final ours = envites.length - theirs;
    final mine = envites.where((envite) => envite.$1 == view.seat).length;
    final raisedOverUs = mine > 0 && theirs > 0;
    final partnerBets = _readsPartner(view)
        ? 0
        : envites.where((envite) => envite.$1 == (view.seat + 2) % 4).length;
    final read =
        (chance -
                theirEnvites.map(envitedSignal).fold(0.0, (a, b) => a + b) -
                (raisedOverUs ? raiseSignal : 0) +
                partnerSignal * partnerBets)
            .clamp(0.0, 1.0);
    final partnerAnswers = envite.responders.length > 1;
    if (envite.ordago) {
      if (_ourNoQuieroLoses(view, envite)) {
        return const Quiero();
      }
      final throwerDesperate = inDesperation(
        us: view.score[1 - team],
        them: view.score[team],
        target: view.rules.target,
        nextMano: teamOf(view.mano) == team,
      );
      final credibleRead = throwerDesperate
          ? read
          : max(0.0, read - ordagoSignal);
      final refusing = nextHandChance(view, give: envite.noQuieroPoints);
      return credibleRead > refusing + (partnerAnswers ? clearOrdago : 0)
          ? const Quiero()
          : const NoQuiero();
    }
    final boldness = personality.boldness;
    final canRaise = view.legal.contains(MoveKind.envido) && ours < maxEnvites;
    if (view.legal.contains(MoveKind.ordago) && read >= 0.9 && boldness > 0.6) {
      return const Ordago();
    }
    if (canRaise && read >= 0.78 - boldness * 0.08) {
      return const Envido(minEnvido);
    }
    final breakEven = StrategicBot.breakEven(
      stake: envite.stake,
      noQuiero: envite.noQuieroPoints,
      tantos: tantos,
    );
    final daring = boldness - 0.5;
    final needed = partnerAnswers
        ? max(breakEven, clearAccept) - 0.025 - daring * 0.12
        : breakEven - 0.04 - daring * 0.25;
    final floor = (raisedOverUs ? raisedFloor : callFloor) - daring * 0.3;
    if (read > needed && read >= floor) {
      return const Quiero();
    }
    final bluffsAgain =
        canRaise &&
        raisedOverUs &&
        _random.nextDouble() < personality.bluffing * 0.15;
    if (bluffsAgain) {
      return const Envido(minEnvido);
    }
    return _ourNoQuieroLoses(view, envite) ? const Quiero() : const NoQuiero();
  }

  /// A «no quiero» is scored at once and ends the match if it takes the
  /// rivals to the target (R-FIN-2): refusing loses for sure, accepting
  /// doesn't.
  bool _ourNoQuieroLoses(SeatView view, Envite envite) =>
      view.score[1 - teamOf(view.seat)] + envite.noQuieroPoints >=
      view.rules.target;

  /// Whether this bot knows its partner's hand from its señas: then the
  /// partner's envite tells it nothing new.
  bool _readsPartner(SeatView view) => readsSenas && view.partnerSenas != null;

  /// The partner said «no quiero» to the bet on the table and left the
  /// answer to this seat: its hand is no help in this lance.
  bool _partnerRefused(SeatView view) {
    final start = view.log.lastIndexWhere(
      (event) => event is EnvidoSaid || event is OrdagoSaid,
    );
    final partner = (view.seat + 2) % 4;
    return view.envite != null &&
        view.log
            .skip(start + 1)
            .any((event) => event is NoQuieroSaid && event.seat == partner);
  }

  /// Who said each envite of the lance being played and how much, in order.
  List<(int, int)> _envitesInLance(SeatView view) {
    final start = view.log.lastIndexWhere((event) => event is LanceStarted);
    return [
      for (final event in view.log.skip(start + 1))
        if (event case EnvidoSaid(:final seat, :final amount)) (seat, amount),
    ];
  }

  /// The chance of winning the match once this hand ends with [give] more
  /// tantos for the rivals, from the deal of the next one, whose mano is
  /// the seat after this hand's and so the other pair's (R-FIN-4).
  static double nextHandChance(SeatView view, {required int give}) {
    final team = teamOf(view.seat);
    return matchChance(
      view.score[team],
      view.score[1 - team] + give,
      view.rules.target,
      mano: teamOf(view.mano) != team,
    );
  }

  /// Tries every way of throwing away 1 to 4 cards and keeps the one whose
  /// hand after drawing does best.
  List<PlayingCard> _bestDiscard(Knowledge knowledge) {
    final cards = knowledge.cards;
    final discards = [
      for (var mask = 1; mask < 16; mask++)
        [
          for (var i = 0; i < 4; i++)
            if (mask & (1 << i) != 0) cards[i],
        ],
    ];
    final screen = knowledge.drawOrders(_random, screenDeals);
    final best = _ranked(knowledge, discards, screen).take(finalists).toList();
    return _ranked(knowledge, best, [
      ...screen,
      ...knowledge.drawOrders(_random, finalDeals),
    ]).first;
  }

  List<List<PlayingCard>> _ranked(
    Knowledge knowledge,
    List<List<PlayingCard>> discards,
    List<Int32List> deals,
  ) {
    final scores = {
      for (final discard in discards)
        discard: knowledge.advantageAfterDrawing([
          for (final card in knowledge.cards)
            if (!discard.contains(card)) card,
        ], deals),
    };
    return [...discards]..sort((a, b) => scores[b]!.compareTo(scores[a]!));
  }
}
