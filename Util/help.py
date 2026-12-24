#!/usr/bin/env python3
"""Help pages generated from the Glossary (docs/help/generated/*.md), for readers of docs/, and the tuning numbers
written into the hand pages (`<!--n:key-->0.45<!--/n-->`, see Util/help.gd figure()).
  python3 Util/help.py gen     rewrite docs/help/generated/ and the figures in docs/help/*.md
  python3 Util/help.py check   fail when they differ from what the Glossary and the tuning now say (run gen)
"""
import os, subprocess, sys, tempfile, filecmp

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PAGES = os.path.join(ROOT, "docs", "help")
OUT = os.path.join(PAGES, "generated")


def run(dest, pages):
    godot = os.environ.get("GODOT_BIN", "godot")
    subprocess.run([godot, "--headless", "--path", ROOT, "-s", "Util/help.gd", "--", dest, pages], check=True, stdout=subprocess.DEVNULL)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    if mode == "gen":
        run(OUT, PAGES)
        print("wrote", len(os.listdir(OUT)), "pages to", OUT, "and the figures in", PAGES)
        return 0
    with tempfile.TemporaryDirectory() as tmp:
        gen, fig = os.path.join(tmp, "generated"), os.path.join(tmp, "pages")
        run(gen, fig)
        want, have = sorted(os.listdir(gen)), sorted(os.listdir(OUT)) if os.path.isdir(OUT) else []
        bad = [f for f in want if f not in have or not filecmp.cmp(os.path.join(gen, f), os.path.join(OUT, f), shallow=False)]
        bad += [f for f in have if f not in want]
        bad += [f for f in sorted(os.listdir(fig)) if not filecmp.cmp(os.path.join(fig, f), os.path.join(PAGES, f), shallow=False)]
        for f in bad:
            print("stale:", f)
        print("help check:", "FAILED, run `python3 Util/help.py gen`" if bad else "ok")
        return 1 if bad else 0


sys.exit(main())
