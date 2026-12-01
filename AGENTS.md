# Más Mus — Agent guide

Flutter app (iOS + Android) to play Mus, the Spanish card game, against bots:
you and a bot partner against two bot rivals. Offline, no backend, no accounts.
Goal of phase 1: a first real version (v1) that plays by the rules, with bots
worth playing against and a table anyone can follow, ready for the stores.

**Project state, decisions and what's next: `docs/ROADMAP.md`** (loaded with this file). Who plays, what they need and the v1 scope: `docs/PRODUCT.md`; every addition must pass "would a real Mus player need this?". To resume work ("sigue", "sigue con M1"), follow the `continue` skill. Update the roadmap in the same PR whenever a milestone finishes, a decision is made or something moves.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them — don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked. No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

- Don't "improve" adjacent code, comments, or formatting. Match existing style.
- Remove imports/variables/functions that YOUR changes made unused; mention (don't delete) pre-existing dead code.
- Every changed line should trace directly to the task.

## 4. Goal-Driven Execution

Turn tasks into verifiable goals ("fix the bug" → "write a failing test, then make it pass") and loop until verified. For multi-step work, state a brief plan with a verification per step.

---

## Architecture

The prototype's UI is gone: every screen lives in `lib/ui/`. The code follows this layout, based on the official Flutter architecture guide without extra state-management packages:

```
lib/
  main.dart          # composition root: builds services/controllers, injects them
  game/              # rules engine, pure Dart (no Flutter imports)
  bots/              # bot players: pick an action from what their seat can see
  controllers/       # ChangeNotifier per flow: runs a match, schedules bot turns, saves it
  services/          # I/O wrappers (storage, preferences). Abstract class + `forTesting()` fake
  ui/<feature>/      # screens + widgets; listen to controllers via ListenableBuilder
  ui/theme/          # design tokens + ThemeData
  ui/widgets/        # components shared by screens: action buttons, chips, bubbles, score
  l10n/              # ARB files
```

Rules:
- **The engine is a pure state machine.** Applying an action to a state returns the next state and the events that happened. It never reads the clock or an unseeded `Random`: shuffles take an injected `Random`, so every hand can be replayed exactly in a test.
- **`docs/RULES.md` is the specification** (#11). The engine implements that document; a rule change edits the spec and its tests in the same PR. Variants (8 or 4 kings, 30 or 40 points…) are fields of the rules config, not `if`s scattered around.
- Code is in English; Mus terms without an English equivalent stay in Spanish (`mano`, `postre`, `envido`, `ordago`, `grande`, `chica`, `pares`, `juego`, `punto`, `senas`).
- Actions and phases are typed (sealed classes / enums), never strings. The UI offers exactly the legal actions the engine returns for the human's seat; it never decides legality itself.
- Bots only see their own seat's view: their cards and the public history. Never other hands or the deck.
- Timing (bots "thinking", pauses so a player can read what happened) lives in controllers behind an injected clock, never in widgets or game logic.
- A match in progress is serializable and survives the app being killed.
- Dependencies are injected through constructors from `main.dart`. No global singletons, no service locators, no static mutable state.
- New dependencies need a clear justification in the PR. Prefer the SDK (e.g. `HapticFeedback` over a vibration plugin).

## UI / UX rules

Played on a phone, in portrait, often one-handed, in sessions that get interrupted (a hand takes a couple of minutes, a match to 40 far longer). Players range from people who have played Mus in bars for decades to people learning it.

- The table answers at a glance: whose turn it is, who is mano, which lance is being played, what each player said in it and what is at stake. No debug text or internal names on screen.
- Your own hand is never covered by controls; controls sit in the thumb zone. Tap targets ≥ 48 dp.
- Nothing the bots do is instant or hidden: every action stays on screen long enough to be read, and the pace is adjustable.
- At the end of a hand every hand is shown, and each lance says who won it, with what, and how many points. The player can check the score.
- Mus vocabulary is used the way players use it (mano, postre, envido, órdago, "no hay mus", medias, duples, la 31…). Beginners get help in the app, not a different vocabulary.
- Every user-visible string goes through `AppLocalizations` (Spanish first, template `lib/l10n/app_es.arb`). No hardcoded strings in widgets.
- Colors, typography, spacing and radii come from theme tokens. No inline `Color(...)` / `TextStyle(...)` in screens. Fonts are bundled: the game works offline.
- Respect platform conventions: iOS swipe-back works, system text scaling up to 200 % doesn't overflow, and `MediaQuery.disableAnimations` gets a static fallback for any non-trivial motion.
- No fake features: nothing on screen that doesn't work (no placeholder rankings, shops, logins or "coming soon" tabs).

## Skills

Project skills live in `.claude/skills/` (`.agents` is a symlink for other agents). The official `dart-flutter` plugin (enabled in `.claude/settings.json`) adds Flutter/Dart skills and the Dart MCP server.

- Resuming the roadmap → `continue`.
- Tests → `flutter-testing` (read the matching file in `.claude/skills/flutter-testing/references/` first); plugin skills `flutter-add-widget-test`, `flutter-add-integration-test`, `dart-add-unit-test`.
- Motion → `flutter-animations` (read `.claude/skills/flutter-animations/references/<type>.md` first).
- Visual design direction → `frontend-design` (principles only; it is web-oriented — translate to Flutter).
- Dart idioms → `dart-best-practices`. Layout bugs → `flutter-fix-layout-issues`. i18n → `flutter-setup-localization`.

## Testing (paranoid mindset)

1. Every new function, widget, or behavior ships with tests, written before or alongside the code.
2. Edge cases are mandatory: empty, zero, boundaries, ties, every branch.
3. Before modifying code, check existing coverage; add tests first if missing.
4. Bugs: first a test that reproduces it, then the fix.
5. **Rules are tested against the spec.** Every rule in `docs/RULES.md` has a test that names it. Hands are built from explicit cards or a stacked deck, never from a random deal.
6. **Scenario tests** drive the engine the way a match does: a stacked deck and a scripted list of actions, then the expected state, events and score breakdown. Build them with the helpers in `test/game/`; don't reach into engine internals.
7. **Simulation tests** (`test/game/simulation_test.dart`) play seeded bot-vs-bot matches and check invariants after every move: the 40 cards are all distinct and accounted for, only the seat to act has legal moves, scores never go down, counts add up, every match ends, and a match restored from JSON plays on identically. 500 matches run with every `tool/ci.sh`; run 20,000 (`just simulate`, on every core) before merging engine changes. A failing seed goes into `_regressions` in that file.
8. Bots get unit tests for canonical decisions (e.g. never "no quiero" with an unbeatable hand) and a seeded benchmark against baseline bots whose win rate must not regress. `test/bots/decisions_pin_test.dart` pins the bots' moves for fixed seeds: a change that moves it is a bot change, measured as one (arena against the bot before), and updates the pin in the same PR; a change meant to keep the decisions (speed, refactor) must leave it alone. `test/bots/results_pin_test.dart` pins what the measurements give for fixed seeds, and `test/bots/evaluation_test.dart` that they give it for any number of workers.
9. **Bot measurements** go through `tool/eval.dart` (`just arena`, `mirror`, `refit`, `drift`, `bot-issue`): every core, the same numbers for the same seeds whatever the worker count, the previous bot from a git ref (`ref@master`), and a cache in `.git/eval/`, shared by every worktree, so nothing is measured twice. Never write throwaway runners or copy the previous bot by hand; never run two measurements at once (the runner waits for the one running, in any worktree). How it was designed and measured: `docs/bot-evaluation.md`.
10. Widget tests for screens, controls, navigation and semantics. Controllers take a fake clock, so no test waits on real time.
11. No `Future.delayed` to hide async timing. Use fakes, explicit pumps, `pumpAndSettle` only when animations settle. Flaky tests get fixed immediately.
12. Test files mirror `lib/` (`lib/game/scoring.dart` → `test/game/scoring_test.dart`). Reuse the services' `forTesting()` fakes; don't invent new mocking patterns.
13. From the first redesigned screen (M3) on: every screen and screen state gets a scenario in the layout matrix (devices × text 100/130/200 % × languages), key screens get goldens, and every user flow gets an end-to-end test in `integration_test/`.
14. Legacy tests that break these rules are brought in line when touched, or deleted together with the legacy code they test.

## Commands

```bash
flutter pub get
dart format .                      # CI runs: dart format --set-exit-if-changed .
flutter analyze
flutter test                       # full suite — a partial pass is a failure
tool/ci.sh                         # exactly what the PR checks run (~1 min): lint, tests, goldens (macOS)
tool/ci.sh all                     # + release builds, e2e on both iPhone sizes and Android; reports local-e2e
flutter test --update-goldens --tags golden   # after an intentional visual change (macOS); review the PNG diff
tool/ci.sh e2e-ios small           # e2e flows (integration_test/) on the small iPhone simulator; also large, e2e-android
flutter test --update-goldens --tags golden test/goldens/branding_test.dart && dart run flutter_launcher_icons && dart run flutter_native_splash:create   # icon and splash (see ROADMAP → Identity for the two files to restore)
just simulate                      # 20,000 simulated matches on every core, before merging engine changes
just arena strategic ref@master    # bots against each other on every core: win rate, style (Markdown); also mirror, refit, drift
just bot-issue                     # everything a bot issue measures, against master's bot, cached (~20 min on the M4)
dart run tool/eval.dart            # the runner's runs, bots and options
flutter devices
flutter run -d <device-id>         # simulator, emulator or device; keep it running for hot reload
```

**Every change must pass `tool/ci.sh` (format, analyze, full `flutter test`, goldens) before it is considered done.** Iterate autonomously until green. Before merging, `tool/ci.sh all` on the pushed head (release builds, e2e on both iPhone sizes and Android) reports the `local-e2e` status `master` requires. `git config core.hooksPath tool/git-hooks` runs `tool/ci.sh` before every push.

When the app is running (via `flutter run` or the Dart MCP server), hot reload after editing UI in `lib/`, and hot restart after changing `main()`, `initState`, or global/static state.

## Workflow

- Work is tracked as GitHub issues in milestones (see `docs/ROADMAP.md` for the current one and the order).
- One branch per issue: `feat/<issue>-<slug>`, `fix/<issue>-<slug>`, `chore/<issue>-<slug>`.
- Conventional commits (`feat:`, `fix:`, `chore:`, `test:`, `docs:`, `build:`, `ci:`, `refactor:`).
- PR body contains `Closes #<issue>`, a summary, and how it was verified (tests + simulator screenshot for UI changes). No co-author trailers and no mention of AI tools in commits or PRs.
- When an issue's done criteria include the owner's review (rules defaults, wireframes, visual direction…), label its PR `owner-review` and never merge it without the owner's OK in chat or on the PR.
- Merge with squash once the required checks (`analyze`, `test`, `goldens`, and `local-e2e` from `tool/ci.sh all` on the pushed head) are green; `master` accepts nothing else. After merging, check the **Builds** and **E2E** runs on `master`; if one fails, fix it in the next PR. Gates and releasing: `docs/RELEASING.md`.
- Never commit secrets: `.env`, keystores, `key.properties` and provisioning profiles stay out of git. Stage files by path; never `git add -A` or `git add .` on a tree you haven't checked.
