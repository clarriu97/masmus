import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/evaluation.dart';
import 'package:masmus/bots/heuristic_bot.dart';
import 'package:masmus/bots/mirror.dart';
import 'package:masmus/bots/strategic_bot.dart';
import 'package:masmus/game/hand_value.dart';
import 'package:masmus/game/match.dart';
import 'package:masmus/game/rules.dart';

MirrorTally _mirror(int from, int to) => playMirror(
  bot: (random) => StrategicBot(Personality.temeraria, random),
  matches: to - from,
  seed: 40 + from,
  rules: const Rules(target: 30),
);

void main() {
  group('lead bands', () {
    test('wait until some pair is within 10 of the target', () {
      expect(LeadBand.of(29, 0, 40), LeadBand.early);
      expect(LeadBand.of(0, 29, 40), LeadBand.early);
      expect(LeadBand.of(30, 0, 40), LeadBand.farAhead);
      expect(LeadBand.of(0, 20, 30), LeadBand.farBehind);
    });

    test('split the lead at its edges', () {
      for (final (lead, band) in [
        (-15, LeadBand.farBehind),
        (-14, LeadBand.behind),
        (-5, LeadBand.behind),
        (-4, LeadBand.level),
        (4, LeadBand.level),
        (5, LeadBand.ahead),
        (14, LeadBand.ahead),
        (15, LeadBand.farAhead),
      ]) {
        expect(LeadBand.of(35, 35 - lead, 40), band, reason: 'lead $lead');
      }
    });
  });

  group('mirror matches', () {
    final tally = _mirror(0, 12);

    test('count every match, its hands and how it ended', () {
      expect(tally.matches, 12);
      expect(tally.ends.fold(0, (sum, n) => sum + n), 12);
      expect(tally.hands, greaterThanOrEqualTo(12));
    });

    test('never accept more órdagos than they answer', () {
      for (final band in LeadBand.values) {
        expect(
          tally.accepted[band.index],
          lessThanOrEqualTo(tally.answered[band.index]),
        );
      }
      expect(tally.thrown.fold(0, (sum, n) => sum + n), greaterThan(0));
    });

    test('a match won by an accepted órdago counts as one', () {
      final ordagos = tally.ends[MatchEnd.ordago.index];
      final accepted = tally.accepted.fold(0, (sum, n) => sum + n);
      expect(ordagos, lessThanOrEqualTo(accepted));
    });

    test('count openings by band, never more envites and órdagos than '
        'openings', () {
      expect(tally.opened.fold(0, (sum, n) => sum + n), greaterThan(0));
      for (final band in LeadBand.values) {
        expect(
          tally.openedEnvite[band.index] + tally.openedOrdago[band.index],
          lessThanOrEqualTo(tally.opened[band.index]),
        );
      }
    });

    test('every match won by an accepted órdago has the band of whoever '
        'threw it', () {
      expect(
        tally.endingOrdago.fold(0, (sum, n) => sum + n),
        tally.ends[MatchEnd.ordago.index],
      );
    });

    test(
      'break the tantos of every counted hand down to the points scored',
      () {
        final sources = [
          for (final lance in tally.tantos) ...lance,
        ].fold(0, (sum, n) => sum + n);
        expect(tally.countedHands, greaterThan(0));
        expect(sources, tally.scored);
        expect(tally.scored, greaterThan(tally.countedHands * 2));
      },
    );

    test('count every match once by its length', () {
      expect(tally.lengths.values.fold(0, (sum, n) => sum + n), tally.matches);
      expect(
        tally.lengths.entries.fold(0, (sum, e) => sum + e.key * e.value),
        tally.hands,
      );
    });

    test('never raise more lances than they open with an envite', () {
      for (final lance in Lance.values) {
        expect(
          tally.raises[lance.index],
          lessThanOrEqualTo(tally.envites[lance.index] * 3),
        );
      }
      expect(tally.envites.fold(0, (sum, n) => sum + n), greaterThan(0));
    });

    test('count every envite that opens a lance once by its amount, never '
        'more bluffs or accepted than said, and an accepted one worth at '
        'least its amount', () {
      expect(
        tally.sizes.values.fold(0, (sum, n) => sum + n),
        tally.envites.fold(0, (sum, n) => sum + n),
      );
      expect(tally.sizes.keys, everyElement(greaterThanOrEqualTo(2)));
      for (final MapEntry(key: amount, value: count) in tally.sizes.entries) {
        expect(tally.sizeBluffs[amount] ?? 0, lessThanOrEqualTo(count));
        final accepted = tally.sizeAccepted[amount] ?? 0;
        expect(accepted, lessThanOrEqualTo(count));
        expect(
          tally.sizeAcceptedTantos[amount] ?? 0,
          greaterThanOrEqualTo(accepted * amount),
        );
      }
    });

    test('count the turns to open of the first and the last to speak, never '
        'more bets than turns or bluffs than bets', () {
      for (final opener in Opener.values) {
        expect(
          tally.openingBets[opener.index],
          lessThanOrEqualTo(tally.openings[opener.index]),
        );
        expect(
          tally.openingBluffs[opener.index],
          lessThanOrEqualTo(tally.openingBets[opener.index]),
        );
      }
      expect(tally.openings[Opener.first.index], greaterThan(0));
      expect(
        tally.openings[Opener.last.index],
        lessThan(tally.openings[Opener.first.index]),
      );
    });

    test('count who won each accepted órdago that ended a match', () {
      expect(
        tally.ordagosWonByThrower,
        lessThanOrEqualTo(tally.ends[MatchEnd.ordago.index]),
      );
      expect(tally.musRounds, greaterThanOrEqualTo(0));
    });

    test('give the same numbers in chunks on any number of workers', () async {
      final single = jsonEncode(tally.toJson());
      for (final (workers, chunk) in [(1, 12), (3, 5), (10, 1)]) {
        final merged = MirrorTally();
        for (final part in await inChunks(
          count: 12,
          workers: workers,
          chunk: chunk,
          run: _mirror,
        )) {
          merged.add(part);
        }
        expect(jsonEncode(merged.toJson()), single, reason: '$workers');
      }
    });

    test('play the arena\'s match of a bot against itself on the same '
        'seed', () {
      StrategicBot bot(Random random) =>
          StrategicBot(Personality.temeraria, random);
      const rules = Rules(target: 30);
      final arena = playArena(a: bot, b: bot, pairs: 3, seed: 40, rules: rules);
      final mirror = playMirror(bot: bot, matches: 3, seed: 40, rules: rules);
      expect(arena.a.hands, 2 * mirror.hands);
      expect(
        arena.a.ordagos + arena.b.ordagos,
        2 * mirror.thrown.fold(0, (sum, n) => sum + n),
      );
      expect(
        arena.a.quieros + arena.b.quieros,
        greaterThanOrEqualTo(2 * mirror.accepted.fold(0, (sum, n) => sum + n)),
      );
    });

    test('survive JSON', () {
      final back = MirrorTally.fromJson(
        jsonDecode(jsonEncode(tally.toJson())) as Map<String, Object?>,
      );
      expect(jsonEncode(back.toJson()), jsonEncode(tally.toJson()));
    });
  });
}
