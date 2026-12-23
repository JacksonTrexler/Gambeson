# Nightly run

`Util/nightly.sh` runs, niced and capped (default 75 min, `NIGHTLY_CAP_MIN`): `--import` (fresh class cache), meta sim (rewrites `Tuning/meta.json`, review with git diff, never auto-committed), 30-seed soak, busy_fight timing (incl. stats per-event line), skill scaling sweep (`Tests/sims/skill_scaling.gd`: damage per AP of every damaging skill by rank and investment against the median; outliers become "Proposed knob changes" lines in `summary.md`, each a `skill.py knob` command to review; nothing is applied), then the AI skill-use sim (`Tests/sims/skill_use.gd`, `ANALYTICS_N` seeds, into `reports/analytics/<date>/`; `summary.md` gets an "AI skill use" section: skills the AI never or rarely casts, across the last 14 days, plus delegate metrics; see `Util/ANALYTICS.md`), then `Util/stats_report.py`. Output: `reports/nightly/<date>/` (gitignored): `summary.md`, logs, `report.html` (Chart.js from cdnjs; the stats view's "Open report" button opens the newest).

Try it: `Util/nightly.sh` (or `NIGHTLY_CAP_MIN=5 META_N=4 Util/nightly.sh`).

Install (3am daily; not done for you):
    sed "s#REPO#$PWD#" Util/nightly.plist > ~/Library/LaunchAgents/com.gambeson.nightly.plist
    launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.gambeson.nightly.plist
Uninstall:
    launchctl bootout gui/$(id -u) ~/Library/LaunchAgents/com.gambeson.nightly.plist && rm ~/Library/LaunchAgents/com.gambeson.nightly.plist

The Mac must be awake at 3am (launchd runs a missed job on wake); `caffeinate` keeps it up during the run.
