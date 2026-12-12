# w49-nightly-fix
Goal: nightly soak failed "Could not resolve external class member" (stale class cache after pull); report.html "0 games from 1 files".
Calls: import is a capped `step` (own log import.log) so it is timed in summary.md. Report: Tuning/meta.json was already read, but the failed night left it empty; nightly now copies the sim's output to $OUT/meta.json and passes `--extra` (deduped by realpath); a 0-games run prints a WARNING pointing at meta.log. Timing lines unchanged. No Tests/ sim-result files exist, so none read.
Done: Util/nightly.sh, Util/stats_report.py, Util/NIGHTLY.md. Tested: zsh -n, report run on Tuning/meta.json (150 games).
