import 'dart:math';

/// How much each tanto of difference weighs, relative to what is left.
/// Fitted on the current bots by `tool/match_chance.dart`.
const matchChanceA = 0.781;

/// What being mano is worth, relative to what is left.
const matchChanceM = 0.090;

/// The chance that the pair with [us] tantos wins the juego against [them],
/// playing to [target], from the deal of a hand in which that pair is [mano]
/// or not: σ((a·(needThem − needUs) ± m) / √(needUs + needThem)).
double matchChance(
  int us,
  int them,
  int target, {
  required bool mano,
  double a = matchChanceA,
  double m = matchChanceM,
}) {
  assert(us >= 0 && them >= 0);
  assert(us < target || them < target);
  if (us >= target) {
    return 1;
  }
  if (them >= target) {
    return 0;
  }
  final needUs = target - us;
  final needThem = target - them;
  final x =
      (a * (needThem - needUs) + (mano ? m : -m)) / sqrt(needUs + needThem);
  return 1 / (1 + exp(-x));
}
