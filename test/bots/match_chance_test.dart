import 'package:flutter_test/flutter_test.dart';
import 'package:masmus/bots/match_chance.dart';

const _targets = [30, 40];

void main() {
  group('at and beyond the target', () {
    for (final target in _targets) {
      for (final mano in [true, false]) {
        test('to $target, mano: $mano', () {
          for (var them = 0; them < target; them++) {
            expect(matchChance(target, them, target, mano: mano), 1);
            expect(matchChance(target + 3, them, target, mano: mano), 1);
            expect(matchChance(them, target, target, mano: mano), 0);
            expect(matchChance(them, target + 3, target, mano: mano), 0);
          }
        });
      }
    }
  });

  for (final target in _targets) {
    group('to $target', () {
      test('stays strictly between 0 and 1 while both are short', () {
        for (var us = 0; us < target; us++) {
          for (var them = 0; them < target; them++) {
            for (final mano in [true, false]) {
              final chance = matchChance(us, them, target, mano: mano);
              expect(chance, inExclusiveRange(0, 1), reason: '$us–$them');
            }
          }
        }
      });

      test('is symmetric: P(a, b, mano) = 1 − P(b, a, postre)', () {
        for (var us = 0; us <= target + 5; us++) {
          for (var them = 0; them <= target + 5; them++) {
            if (us >= target && them >= target) {
              continue;
            }
            for (final mano in [true, false]) {
              expect(
                matchChance(us, them, target, mano: mano),
                closeTo(1 - matchChance(them, us, target, mano: !mano), 1e-12),
                reason: '$us–$them, mano: $mano',
              );
            }
          }
        }
      });

      test('grows with our tantos and falls with theirs', () {
        for (var us = 0; us < target; us++) {
          for (var them = 0; them < target; them++) {
            for (final mano in [true, false]) {
              final chance = matchChance(us, them, target, mano: mano);
              expect(
                matchChance(us + 1, them, target, mano: mano),
                greaterThan(chance),
                reason: '$us–$them',
              );
              expect(
                matchChance(us, them + 1, target, mano: mano),
                lessThan(chance),
                reason: '$us–$them',
              );
            }
          }
        }
      });

      test('being mano is never worse than being postre', () {
        for (var us = 0; us < target; us++) {
          for (var them = 0; them < target; them++) {
            expect(
              matchChance(us, them, target, mano: true),
              greaterThan(matchChance(us, them, target, mano: false)),
            );
          }
        }
      });
    });
  }

  group('agrees with the measured table to 40', () {
    for (final mano in [true, false]) {
      test('mano: $mano', () {
        expect(matchChance(0, 0, 40, mano: mano), closeTo(0.5, 0.01));
        expect(matchChance(35, 25, 40, mano: mano), closeTo(0.85, 0.03));
        expect(matchChance(35, 30, 40, mano: mano), closeTo(0.71, 0.03));
        expect(matchChance(5, 0, 40, mano: mano), closeTo(0.60, 0.03));
      });
    }

    test('the mano is ahead when both pairs are close', () {
      expect(matchChance(37, 37, 40, mano: true), greaterThan(0.5));
    });
  });

  test('each target has its own constants', () {
    expect(matchChanceConstants.keys, unorderedEquals(_targets));
    for (final target in _targets) {
      final (:a, :m) = matchChanceConstants[target]!;
      expect(
        matchChance(target - 5, target - 10, target, mano: true),
        matchChance(target - 5, target - 10, target, mano: true, a: a, m: m),
      );
    }
    expect(matchChanceConstants[30], isNot(matchChanceConstants[40]));
  });

  test('takes other constants', () {
    expect(matchChance(10, 0, 40, mano: true, a: 0, m: 0), 0.5);
  });
}
