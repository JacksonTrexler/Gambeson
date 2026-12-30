#!/bin/zsh
# The Mac's night shift (Util/NIGHTLY.md): meta sim, 30-seed soak, busy_fight timing (with the stats per-event line), a skill scaling sweep
# (proposes knob changes in summary.md, edits none), then one
# report.html. Niced, under a total cap, into reports/nightly/<date>/ (gitignored). Commits nothing: Tuning/meta.json is
# rewritten in place for you to review. Knobs: NIGHTLY_CAP_MIN (default 75), NIGHTLY_NICE (15), GODOT (godot), META_N (40), ANALYTICS_N (6 open-field seeds), ANALYTICS_SC_N (3 seeds a map scenario).
cd "${0:A:h}/.." || exit 1
CAP=$(( ${NIGHTLY_CAP_MIN:-75} * 60 ))
GODOT=${GODOT:-godot}
DAY=$(date +%F)
OUT="reports/nightly/$DAY"
mkdir -p "$OUT"
START=$SECONDS
SUM="$OUT/summary.md"
echo "# Nightly $DAY (cap $((CAP/60)) min)" > "$SUM"

# step NAME LOGFILE cmd...: runs niced, killed when the total cap is spent; records status and seconds
step() {
	local name=$1 log=$2; shift 2
	local left=$(( CAP - (SECONDS - START) ))
	if (( left <= 0 )); then echo "- $name: skipped (cap spent)" >> "$SUM"; return; fi
	local t0=$SECONDS
	nice -n ${NIGHTLY_NICE:-15} caffeinate -is "$@" > "$OUT/$log" 2>&1 &
	local pid=$! state=done
	while kill -0 $pid 2>/dev/null; do
		if (( SECONDS - t0 >= left )); then
			pkill -TERM -P $pid 2>/dev/null; kill -TERM $pid 2>/dev/null; sleep 2
			pkill -KILL -P $pid 2>/dev/null; kill -KILL $pid 2>/dev/null; state="KILLED at cap"; break
		fi
		sleep 5
	done
	wait $pid 2>/dev/null; local rc=$?
	echo "- $name: $state in $((SECONDS - t0)) s, exit $rc, log $log" >> "$SUM"
}

step "import" import.log $GODOT --headless --path . --import  # a pull leaves the class cache stale ("Could not resolve external class member")
step "meta sim" meta.log $GODOT --headless --path . -s Tests/sims/meta_sim.gd -- n=${META_N:-40}
step "soak (30 seeds)" soak.log $GODOT --headless --path . -s Tests/run.gd -- soak combat
step "busy_fight timing" busy_fight.log $GODOT --headless --path . -s Tests/sims/busy_fight.gd
step "skill scaling" scaling.log $GODOT --headless --path . -s Tests/sims/skill_scaling.gd -- record=docs/balance/rank-standing.md  # F261: report only; the rank and stat standing record (docs/balance/rank-standing.md) kept current
# Util/ANALYTICS.md: the open field every night (ANALYTICS_N seeds) plus two of the five map scenarios, rotating by day of year (ANALYTICS_SC_N seeds each):
# about 100 s a night (open 6 x 6 s, two scenarios 3 seeds each at 4-30 s a seed), each scenario in about two nights of five.
SCEN=(choke water long fog stars)
DOY=$((10#$(date +%j)))
step "ai skill use" skill_use.log $GODOT --headless --path . -s Tests/sims/skill_use.gd -- n=${ANALYTICS_N:-6} tag=nightly scenarios=open
step "ai skill use (maps ${SCEN[$((DOY % 5 + 1))]} ${SCEN[$(((DOY + 2) % 5 + 1))]})" skill_use_maps.log $GODOT --headless --path . -s Tests/sims/skill_use.gd -- n=${ANALYTICS_SC_N:-3} tag=nightly scenarios=${SCEN[$((DOY % 5 + 1))]},${SCEN[$(((DOY + 2) % 5 + 1))]}

{
	echo; echo "## Results"
	bad=$(grep -lE "SCRIPT ERROR|Parse Error|Could not resolve external class" "$OUT"/*.log 2>/dev/null | xargs -n1 basename 2>/dev/null | tr '\n' ' ')
	[ -n "$bad" ] && echo "WARNING: script errors in $bad- the night's numbers below are not a baseline (2026-12-12's busy_fight ran with units missing their skills and read as a regression the next day)"
	grep -E "checks, .* failed|FAIL" "$OUT/soak.log" | tail -5
	grep -E "^STATS|OUTCOME|budget" "$OUT/busy_fight.log" | tail -12
	grep -iE "spread|win" "$OUT/meta.log" | tail -6
	echo; echo "## Proposed knob changes (skill scaling; report only, nothing applied)"
	grep -E "^PROPOSE|^SCALE summary" "$OUT/scaling.log" | sed 's/^PROPOSE /- /; s/^SCALE summary/- summary/' | head -40
	echo; echo "meta.json: \`git diff --stat Tuning/meta.json\` (not committed)"
	echo; python3 Util/analytics.py nightly --out "$OUT"  # the AI's skill use across seeds and days, then delegate metrics
} >> "$SUM"
grep -E "^STATS|OUTCOME" "$OUT/busy_fight.log" > "$OUT/timing.txt"
cp Tuning/meta.json "$OUT/meta.json" 2>/dev/null  # the night's sim output, read beside the played-game stats
python3 Util/stats_report.py --out "$OUT" --timing "$OUT/timing.txt" --extra "$OUT/meta.json" >> "$SUM" 2>&1
echo "Total $((SECONDS - START)) s. Report: $OUT/report.html" >> "$SUM"
