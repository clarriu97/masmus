import 'dart:math';

import 'package:masmus/bots/arena.dart';
import 'package:masmus/bots/bot.dart';
import 'package:masmus/bots/heuristic_bot.dart';
import 'package:masmus/bots/random_bot.dart';
import 'package:masmus/bots/strategic_bot.dart';

/// A `StrategicBot` of another commit, by personality name.
typedef RefBot = Bot Function(String personality, Random random);

/// A bot as the command line names it: `strategic[:personality]`,
/// `heuristic[:personality]`, `random`, or `ref@<git-ref>[:personality]`
/// for the `StrategicBot` of another commit. El Calculador by default.
final class BotSpec {
  const BotSpec._(this.kind, this.personality, this.ref);

  factory BotSpec.parse(String text) {
    final at = text.indexOf('@');
    final colon = text.lastIndexOf(':');
    final hasPersonality = colon > at;
    final head = hasPersonality ? text.substring(0, colon) : text;
    final personality = hasPersonality
        ? text.substring(colon + 1)
        : Personality.calculador.name;
    if (!Personality.values.any((p) => p.name == personality)) {
      throw FormatException(
        'No personality «$personality»: '
        '${Personality.values.map((p) => p.name).join(', ')}',
      );
    }
    if (head.startsWith('ref@') && head.length > 4) {
      return BotSpec._('ref', personality, head.substring(4));
    }
    return switch (head) {
      'strategic' || 'heuristic' => BotSpec._(head, personality, null),
      'random' when !hasPersonality => const BotSpec._('random', '', null),
      _ => throw FormatException(
        'No bot «$text»: strategic, heuristic, random or ref@<git-ref>, '
        'each but random with an optional :personality',
      ),
    };
  }

  final String kind;
  final String personality;

  /// The git ref of a `ref` bot, as given.
  final String? ref;

  bool get isRef => kind == 'ref';

  /// How reports and cache keys name it, with [sha] for a ref bot.
  String name([String? sha]) => switch (kind) {
    'random' => 'random',
    'ref' => 'ref@${_short(sha ?? ref!)}:$personality',
    _ => '$kind:$personality',
  };

  /// The file that defines it: its code, and what that imports, decide
  /// what it does.
  String get entry => switch (kind) {
    'random' => 'lib/bots/random_bot.dart',
    'heuristic' => 'lib/bots/heuristic_bot.dart',
    _ => 'lib/bots/strategic_bot.dart',
  };

  /// How cache keys name it: a ref bot is a `StrategicBot` like any other,
  /// told apart by its code, so the issue after reads back what this one
  /// measured of today's bot.
  String get cacheName => isRef ? 'strategic:$personality' : name();

  /// The factory of this bot; a ref bot through [refBots], by commit [sha].
  BotFactory factory({String? sha, Map<String, RefBot> refBots = const {}}) {
    final personality = this.personality;
    switch (kind) {
      case 'random':
        return RandomBot.new;
      case 'heuristic':
        final p = Personality.values.byName(personality);
        return (random) => HeuristicBot(p, random);
      case 'strategic':
        final p = Personality.values.byName(personality);
        return (random) => StrategicBot(p, random);
      default:
        final bot = refBots[sha]!;
        return (random) => bot(personality, random);
    }
  }

  static String _short(String ref) =>
      RegExp(r'^[0-9a-f]{40}$').hasMatch(ref) ? ref.substring(0, 10) : ref;
}
