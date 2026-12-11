# w47-nightly (F256, F257, F258)
Readings: Prefs.get_pref loaded cfg then get_value (default arg already given; log noise from missing key/file). meta_sim writes Tuning/meta.json; busy_fight prints a STATS per-event line (stats on) so it is the "stats per-event timing"; soak = `Tests/run.gd -- soak`.
Calls:
- F256: `has_section_key` guard in Prefs.get_pref only.
- Soak step runs `soak combat` (the only test the word changes), not the whole suite.
- Per-event timing = the STATS line of the one busy_fight run (no separate sim).
- Cap: NIGHTLY_CAP_MIN default 75; each step killed when the total is spent; later steps skipped.
- meta sim rewrites tracked Tuning/meta.json in place, uncommitted (as the card says).
- F257: no webview; stats_report.py (Chart.js 4.4.1, cdnjs) merges meta.json + user://stats buckets (macOS path default). Scenario chart empty for sim meta (no scenario rows), says so.
- "Open report" button in StatsView (not HUD): newest reports/nightly/*/report.html via OS.shell_open; label says if none.
- /reports/ gitignored. Plist uses REPO placeholder, sed-installed; NOT installed.
Test: stats_test.test_report_html (fixture Tests/fixtures/stats_fixture.json).
Done: all. Real run (cap 9, META_N=4): 70 s, all steps exit 0.
