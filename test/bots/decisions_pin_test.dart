import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/heuristic_bot.dart';
import 'package:masmus/bots/strategic_bot.dart';
import 'package:masmus/game/match.dart';
import 'package:masmus/game/rules.dart';
import 'package:masmus/game/table.dart';

/// FNV-1a over every hand as it ends: its cards, discards, log and outcomes.
int _fingerprint(Personality personality, Rules rules, Iterable<int> seeds) {
  var hash = 0x811c9dc5;
  for (final seed in seeds) {
    final random = Random(seed);
    playMatch(
      MatchState.start(seed: seed, rules: rules),
      [for (final _ in seats) StrategicBot(personality, random)],
      onHand: (match) {
        for (final unit in utf8.encode(jsonEncode(match.toJson()))) {
          hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
        }
      },
    );
  }
  return hash;
}

const _rules = {
  '8 reyes, 40': Rules(),
  '4 reyes, 30': Rules(kings: Kings.four, target: 30),
  'sin señas': Rules(senas: false),
};

/// Recorded with #135 (a credible órdago lowers the read of whoever
/// answers it, and `matchChance` refitted). A change here means the bots
/// decide differently for the same seeds: a bot change, to be measured as
/// one.
const _pinned = {
  'prudente, 8 reyes, 40': 1310498015,
  'prudente, 4 reyes, 30': 3348314203,
  'prudente, sin señas': 4156830078,
  'temeraria, 8 reyes, 40': 1474980657,
  'temeraria, 4 reyes, 30': 779201362,
  'temeraria, sin señas': 683154267,
  'calculador, 8 reyes, 40': 2668003440,
  'calculador, 4 reyes, 30': 4104734252,
  'calculador, sin señas': 3398586230,
  'farolero, 8 reyes, 40': 1301364809,
  'farolero, 4 reyes, 30': 2142678297,
  'farolero, sin señas': 1488482440,
};

void main() {
  for (final personality in Personality.values) {
    for (final MapEntry(key: name, value: rules) in _rules.entries) {
      test('${personality.name} plays the pinned moves, $name', () {
        expect(
          _fingerprint(personality, rules, [11, 12, 13]),
          _pinned['${personality.name}, $name'],
        );
      });
    }
  }
}
