#!/usr/bin/env bash
# Builds the example unit recipe the way `god build unit` does (headless, into a scratch folder) and runs `unit.py check` on what came out: the tool's
# rules on a real forge output, which a test cannot do (it cannot write Scenes/). Exit 0 when the unit was built and the check finds nothing.
# Wired in the verify and land loops beside the other tool checks (docs/plans/wt16-arenas.md). Usage: Util/unit_build_check.sh [recipe]
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 2
recipe=${1:-docs/recipes/unit-example.json}
out=$(mktemp -d "${TMPDIR:-/tmp}/unit_build_check.XXXXXX")
trap 'rm -rf "$out"' EXIT
Util/god build unit --recipe "$recipe" --agent --to "$out" > "$out/build.log" 2>&1 || { echo "unit build check FAILED: god build unit"; tail -5 "$out/build.log"; exit 1; }
ls "$out"/Scenes/*.tscn > /dev/null 2>&1 || { echo "unit build check FAILED: no scene written"; tail -5 "$out/build.log"; exit 1; }
python3 Util/unit.py check --scenes "$out/Scenes" || { echo "unit build check FAILED: unit.py check"; exit 1; }
echo "unit build check ok"
