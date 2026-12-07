# w32-heads-skill
Goal: `sprites.py heads` + extract-heads skill + gitignore /Assets/heads/.
Calls (questions): neck = narrowest row below widest head row (top 60%) under 0.75x width; fallback 0.4 of height; largest island only; skip `*-head-*` sprites (already heads); default match unit-*,monster-*; output Assets/heads/<sheet>/<name>-head.png.
Built: Util/sprites.py heads, .gitignore, .claude/skills/extract-heads/SKILL.md.
Run: sheet-astral-auto + sheet-base-sprites-void-shades-monsters-auto -> 83 crops (25 + 58), reviewed by eye on contact sheets: about 55 look right (humanoid units, void archer/knights/shades, goblins, skeleton); bad: 1-3px specks, blobs/slimes, floaters, golems, treants, gargoyles, griffin, wide wizard.
Review done by me, no agent. No test added (tool check only).
