import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/match_chance.dart';
import 'package:masmus/bots/match_chance_fit.dart';
import 'package:masmus/bots/mirror.dart';
import 'package:masmus/game/hand_value.dart';
import 'package:masmus/game/match.dart';

String percent(double value) => '${(value * 100).toStringAsFixed(1)} %';

String _rate(int wins, int total) {
  if (total == 0) {
    return '—';
  }
  final (low, high) = wilson(wins, total);
  return '${percent(wins / total)} (${percent(low)}–${percent(high)})';
}

String _three(double value) => value.toStringAsFixed(3);

/// An arena between [a] and [b]: who wins, and how each plays.
String arenaReport(ArenaResult result, {required String a, required String b}) {
  String rate(Style style, int count) =>
      style.perHand(count).toStringAsFixed(2);
  String bluffShare(Style style) => style.envites + style.ordagos == 0
      ? '—'
      : percent(style.bluffs / (style.envites + style.ordagos));
  String noQuieroLosses(Style style) =>
      '${style.noQuieroLosses} (${style.noQuieroLossesToOrdago} to an órdago)';
  final (low, high) = result.interval;
  final [none, one, both] = result.pairs;
  return '''
| | $a | $b |
|---|---|---|
| Matches won | ${percent(result.winRateA)} (95 % over ${none + one + both} pairs: ${percent(low)}–${percent(high)}) | ${percent(1 - result.winRateA)} |
| Envites per hand | ${rate(result.a, result.a.envites)} | ${rate(result.b, result.b.envites)} |
| Órdagos per hand | ${rate(result.a, result.a.ordagos)} | ${rate(result.b, result.b.ordagos)} |
| Mus cut per hand | ${rate(result.a, result.a.cuts)} | ${rate(result.b, result.b.cuts)} |
| Accepts | ${percent(result.a.acceptShare)} | ${percent(result.b.acceptShare)} |
| Bets without the best hand | ${bluffShare(result.a)} | ${bluffShare(result.b)} |
| Matches lost by a «no quiero» | ${noQuieroLosses(result.a)} | ${noQuieroLosses(result.b)} |

Deals $a won in both matches / one / neither: $both / $one / $none. The
interval comes from these pairs, not from the matches as if independent.

Hands per match: ${result.handsPerMatch.toStringAsFixed(2)}.''';
}

/// Mirror matches: how they end, the órdagos and the openings by lead band,
/// and where the tantos come from.
String mirrorReport(MirrorTally tally) {
  String share(int count) => percent(count / tally.matches);
  String perHand(int count, [int? hands]) =>
      (count / (hands ?? tally.hands)).toStringAsFixed(2);
  String quantile(double q) {
    var seen = 0;
    for (final MapEntry(key: hands, value: count) in tally.lengths.entries) {
      seen += count;
      if (seen >= q * tally.matches) {
        return '$hands';
      }
    }
    return '—';
  }

  final counted = tally.countedHands;
  int sum(Iterable<int> values) => values.fold(0, (a, b) => a + b);
  final ordagoEnds = tally.ends[MatchEnd.ordago.index];
  return '''
Hands per match: ${(tally.hands / tally.matches).toStringAsFixed(2)}. Matches
ended by the count ${share(tally.ends[MatchEnd.count.index])}, by a «no
quiero» ${share(tally.ends[MatchEnd.noQuiero.index])}, by an órdago
${share(tally.ends[MatchEnd.ordago.index])}.

| Lead of the pair that acts | Órdagos thrown per match | Órdagos accepted (95 %) | Answered |
|---|---|---|---|
${[for (final band in LeadBand.values) '| ${band.label} | ${(tally.thrown[band.index] / tally.matches).toStringAsFixed(3)} | ${_rate(tally.accepted[band.index], tally.answered[band.index])} | ${tally.answered[band.index]} |'].join('\n')}

| Lead of the pair that opens | Openings | Envite | Órdago | Matches ended by its accepted órdago |
|---|---|---|---|---|
${[for (final band in LeadBand.values) '| ${band.label} | ${tally.opened[band.index]} | ${_rate(tally.openedEnvite[band.index], tally.opened[band.index])} | ${_rate(tally.openedOrdago[band.index], tally.opened[band.index])} | ${share(tally.endingOrdago[band.index])} |'].join('\n')}

Hands per match at the 10, 25, 50, 75 and 90 % of matches: ${[
    for (final q in [0.1, 0.25, 0.5, 0.75, 0.9]) quantile(q),
  ].join(' / ')}.

Tantos per hand counted without an accepted órdago ($counted hands), both
pairs: ${perHand(tally.scored, counted)}.

| Lance | ${[for (final source in TantoSource.values) source.label].join(' | ')} | Total | Envites per hand | Raises per hand |
|---|${'---|' * (TantoSource.values.length + 3)}
${[
    for (final lance in Lance.values) '| ${lance.name} | ${[for (final source in TantoSource.values) perHand(tally.tantos[lance.index][source.index], counted)].join(' | ')} | ${perHand(sum(tally.tantos[lance.index]), counted)} | ${perHand(tally.envites[lance.index])} | ${perHand(tally.raises[lance.index])} |',
  ].join('\n')}

| Who opens | Turns to open | Envite or órdago | Bluff (without the best hand) |
|---|---|---|---|
${[for (final opener in Opener.values) '| ${opener.label} | ${tally.openings[opener.index]} | ${_rate(tally.openingBets[opener.index], tally.openings[opener.index])} | ${_rate(tally.openingBluffs[opener.index], tally.openings[opener.index])} |'].join('\n')}

| Envite that opens a lance | Share | Bluff (without the best hand) | Accepted | Tantos per accepted envite |
|---|---|---|---|---|
${[for (final MapEntry(key: amount, value: count) in tally.sizes.entries) '| $amount | ${_rate(count, sum(tally.sizes.values))} | ${_rate(tally.sizeBluffs[amount] ?? 0, count)} | ${_rate(tally.sizeAccepted[amount] ?? 0, count)} | ${(tally.sizeAccepted[amount] ?? 0) == 0 ? '—' : ((tally.sizeAcceptedTantos[amount] ?? 0) / tally.sizeAccepted[amount]!).toStringAsFixed(2)} |'].join('\n')}

Rounds of mus per hand: ${perHand(tally.musRounds)}. Matches ended by an
accepted órdago won by its thrower: ${ordagoEnds == 0 ? '—' : percent(tally.ordagosWonByThrower / ordagoEnds)}.''';
}

/// The refit of [matchChance] to [target], as `tool/match_chance.dart`
/// always printed it.
String refitReport(ScoreTable table, {required int target}) {
  final fit = fitMatchChance(table, target: target);
  String interval(double value, double error) =>
      '${_three(value)} (95 %: ${_three(value - 1.96 * error)}–'
      '${_three(value + 1.96 * error)})';
  String cell(int us, int them, {required bool mano}) {
    final tally = table.cells[(us: us, them: them, mano: mano)];
    final observed = tally == null || tally.deals == 0
        ? '—'
        : '${_three(tally.wins / tally.deals)} (n = ${tally.deals})';
    return '| $us–$them ${mano ? 'mano' : 'postre'} | '
        '${_three(matchChance(us, them, target, mano: mano))} | '
        '${_three(matchChance(us, them, target, mano: mano, a: fit.a, m: fit.m))}'
        ' | $observed |';
  }

  String shown(double? value) => value == null ? '—' : _three(value);
  final shipped = {
    for (final bin in calibration(table, target: target)) bin.decile: bin,
  };
  final fitted = {
    for (final bin in calibration(table, target: target, a: fit.a, m: fit.m))
      bin.decile: bin,
  };
  return '''
${table.hands} hands, ${(table.hands / table.matches).toStringAsFixed(2)} per match.

| | In the code | Fitted |
|---|---|---|
| a | ${matchChanceConstants[target]!.a} | ${interval(fit.a, fit.aError)} |
| m | ${matchChanceConstants[target]!.m} | ${interval(fit.m, fit.mError)} |

Calibration by decile of the predicted chance (deals of one match are
correlated, so the intervals are somewhat optimistic):

| Decile | Deals (code) | Predicted | Observed | Deals (fitted) | Predicted | Observed |
|---|---|---|---|---|---|---|
${[for (var decile = 0; decile < 10; decile++)
    if (shipped[decile] != null || fitted[decile] != null) '| $decile | ${shipped[decile]?.deals ?? '—'} | ${shown(shipped[decile]?.predicted)} | ${shown(shipped[decile]?.observed)} | ${fitted[decile]?.deals ?? '—'} | ${shown(fitted[decile]?.predicted)} | ${shown(fitted[decile]?.observed)} |'].join('\n')}

| Score | Code | Fitted | Observed |
|---|---|---|---|
${[
    for (final (us, them) in [(0, 0), (target - 5, target - 15), (target - 5, target - 10), (target - 3, target - 3)])
      for (final mano in [true, false]) cell(us, them, mano: mano),
  ].join('\n')}''';
}

/// The strict drift check: every decile with 50 deals or more within
/// 3·√(2p(1−p)/n) of what [matchChance] predicts.
String driftReport(ScoreTable table, {required int target}) {
  final failing = {
    for (final (:bin, tolerance: _) in driftFailures(table, target: target))
      bin.decile,
  };
  final bins = calibration(table, target: target);
  return '''
${failing.isEmpty ? '**Passes**' : '**Fails** at decile${failing.length > 1 ? 's' : ''} ${failing.join(', ')}'}: the shipped constants against ${table.matches} matches.

| Decile | Deals | Predicted | Observed | Tolerance | |
|---|---|---|---|---|---|
${[for (final bin in bins) '| ${bin.decile} | ${bin.deals} | ${_three(bin.predicted)} | ${_three(bin.observed)} | ${bin.deals < 50 ? '—' : '± ${_three(driftTolerance(bin))}'} | ${bin.deals < 50
        ? 'not judged'
        : failing.contains(bin.decile)
        ? '✗'
        : '✓'} |'].join('\n')}''';
}
