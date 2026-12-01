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

/// Recorded from master at 96a9318. A change here means the bots decide
/// differently for the same seeds: a bot change, to be measured as one.
const _pinned = {
  'prudente, 8 reyes, 40': 2769563325,
  'prudente, 4 reyes, 30': 4229406875,
  'prudente, sin señas': 939543363,
  'temeraria, 8 reyes, 40': 3261289152,
  'temeraria, 4 reyes, 30': 3246905830,
  'temeraria, sin señas': 1346453288,
  'calculador, 8 reyes, 40': 253782273,
  'calculador, 4 reyes, 30': 274500196,
  'calculador, sin señas': 2183049157,
  'farolero, 8 reyes, 40': 746092751,
  'farolero, 4 reyes, 30': 4074116370,
  'farolero, sin señas': 202500940,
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
