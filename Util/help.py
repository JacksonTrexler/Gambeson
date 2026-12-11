#!/usr/bin/env python3
"""Help pages generated from the Glossary (docs/help/generated/*.md), for readers of docs/.
  python3 Util/help.py gen     rewrite docs/help/generated/
  python3 Util/help.py check   fail when they differ from what the Glossary now says (run gen)
"""
import os, subprocess, sys, tempfile, filecmp

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "docs", "help", "generated")


def run(dest):
    godot = os.environ.get("GODOT_BIN", "godot")
    subprocess.run([godot, "--headless", "--path", ROOT, "-s", "Util/help.gd", "--", dest], check=True, stdout=subprocess.DEVNULL)


def main():
    mode = sys.argv[1] if len(sys.argv) > 1 else "check"
    if mode == "gen":
        run(OUT)
        print("wrote", len(os.listdir(OUT)), "pages to", OUT)
        return 0
    with tempfile.TemporaryDirectory() as tmp:
        run(tmp)
        want, have = sorted(os.listdir(tmp)), sorted(os.listdir(OUT)) if os.path.isdir(OUT) else []
        bad = [f for f in want if f not in have or not filecmp.cmp(os.path.join(tmp, f), os.path.join(OUT, f), shallow=False)]
        bad += [f for f in have if f not in want]
        for f in bad:
            print("stale:", f)
        print("help check:", "FAILED, run `python3 Util/help.py gen`" if bad else "ok")
        return 1 if bad else 0


sys.exit(main())
