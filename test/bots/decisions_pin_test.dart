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

/// Recorded with #140 (a bluff likelier after every paso said before in
/// the lance, up to 0.35). A change here means the bots
/// decide differently for the same seeds: a bot change, to be measured as
/// one.
const _pinned = {
  'prudente, 8 reyes, 40': 3621811505,
  'prudente, 4 reyes, 30': 1275348481,
  'prudente, sin señas': 1340653088,
  'temeraria, 8 reyes, 40': 1415012058,
  'temeraria, 4 reyes, 30': 2674987763,
  'temeraria, sin señas': 3470333623,
  'calculador, 8 reyes, 40': 1870321918,
  'calculador, 4 reyes, 30': 3917881525,
  'calculador, sin señas': 1601886692,
  'farolero, 8 reyes, 40': 2507855150,
  'farolero, 4 reyes, 30': 4211565811,
  'farolero, sin señas': 2590913830,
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
