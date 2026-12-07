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

/// Recorded with #157 (a rival's envite lowers the read by 0.18, and
/// `matchChance` refitted). A change here means the bots
/// decide differently for the same seeds: a bot change, to be measured as
/// one.
const _pinned = {
  'prudente, 8 reyes, 40': 2022046573,
  'prudente, 4 reyes, 30': 1930666741,
  'prudente, sin señas': 471791652,
  'temeraria, 8 reyes, 40': 2392521422,
  'temeraria, 4 reyes, 30': 3548154726,
  'temeraria, sin señas': 3584957162,
  'calculador, 8 reyes, 40': 1926816700,
  'calculador, 4 reyes, 30': 4162358707,
  'calculador, sin señas': 668358336,
  'farolero, 8 reyes, 40': 509541930,
  'farolero, 4 reyes, 30': 1353925642,
  'farolero, sin señas': 85941373,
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
