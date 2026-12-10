import 'dart:math';

/// For each target: how much each tanto of difference weighs ([a]) and
/// what being mano is worth ([m]), relative to what is left. Fitted on the
/// current bots by `tool/match_chance.dart`, 20,000 matches each; matches to
/// 30 are shorter in hands, so they get their own.
const matchChanceConstants = <int, ({double a, double m})>{
  30: (a: 0.717, m: 0.095),
  40: (a: 0.721, m: 0.095),
};

/// The chance that the pair with [us] tantos wins the juego against [them],
/// playing to [target], from the deal of a hand in which that pair is [mano]
/// or not, with the [matchChanceConstants] of [target] unless given:
/// σ((a·(needThem − needUs) ± m) / √(needUs + needThem)).
double matchChance(
  int us,
  int them,
  int target, {
  required bool mano,
  double? a,
  double? m,
}) {
  assert(us >= 0 && them >= 0);
  assert(us < target || them < target);
  if (us >= target) {
    return 1;
  }
  if (them >= target) {
    return 0;
  }
  final constants = matchChanceConstants[target]!;
  a ??= constants.a;
  m ??= constants.m;
  final needUs = target - us;
  final needThem = target - them;
  final x =
      (a * (needThem - needUs) + (mano ? m : -m)) / sqrt(needUs + needThem);
  return 1 / (1 + exp(-x));
}
