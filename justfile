# Más Mus: the commands that are run again and again. `just` lists them.
# CI runs tool/ci.sh, which `just ci` runs too.

default:
    @just --list

# lint, unit and widget tests, goldens: what the PR checks run (~1 min)
ci *ARGS:
    tool/ci.sh {{ARGS}}

# the evaluation runner, compiled when its sources changed
eval *ARGS: _eval
    build/eval/eval {{ARGS}}

# duplicate matches of A against B (bots: strategic, heuristic, random, ref@REF, each with :personality)
arena A B PAIRS="10000" *ARGS: _eval
    build/eval/eval arena {{A}} {{B}} --pairs {{PAIRS}} {{ARGS}}

# BOT in four seats: hands per match, how matches end, órdagos by lead band, where the tantos come from
mirror BOT="strategic" *ARGS: _eval
    build/eval/eval mirror {{BOT}} {{ARGS}}

# refit matchChance's a and m to TARGET with 20,000 matches
refit TARGET="40" *ARGS: _eval
    build/eval/eval refit --target {{TARGET}} {{ARGS}}

# the strict drift check of matchChance, 20,000 matches to 40 and to 30
drift *ARGS: _eval
    build/eval/eval drift {{ARGS}}

# the 20,000-match simulation of the engine's invariants, on every core
simulate MATCHES="20000":
    SIMULATION_MATCHES={{MATCHES}} caffeinate -i flutter test test/game/simulation_test.dart

# everything a bot issue measures, against REF (master by default)
bot-issue REF="master" *ARGS: _eval
    build/eval/eval issue --ref {{REF}} {{ARGS}}

_eval:
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ ! -x build/eval/eval ]] || [[ -n "$(find lib tool/eval tool/eval.dart -name '*.dart' -newer build/eval/eval | head -1)" ]]; then
      mkdir -p build/eval
      dart compile exe tool/eval.dart -o build/eval/eval >/dev/null
    fi
