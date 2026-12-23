#!/bin/bash
# Parity of the two content rule sets (docs/plans/forges.md 4.3): the Python checks and the game's
# (Scripts/Forge/ContentCheck.gd, run by Util/forge_check.gd). In a scratch copy of the project, each row of the
# table below mutates real files, runs the row's Python check and forge_check, and compares the files each flags:
# a row passes when both flag the same files and at least one. A rule added to one side alone fails its row.
#   Util/parity.sh [scratch dir] [row words...]   (default scratch: $TMPDIR/gambeson-parity; never the project itself)
# Run it after touching a rule on either side. Exit 1 when a row disagrees or the clean copy isn't clean.
set -u
SRC=$(cd "$(dirname "$0")/.." && pwd)
DST=${1:-${TMPDIR:-/tmp}/gambeson-parity}
shift 2>/dev/null
WANT="$*"
case "$(cd "$(dirname "$DST")" 2>/dev/null && pwd)/$(basename "$DST")" in "$SRC"|"$SRC"/*) echo "parity: the scratch copy must be outside the project"; exit 2;; esac

# tool | what | edit (bash, run in the copy). ed FILE 'perl expr' edits a file in place.
ROWS=$(cat <<'EOF'
skill|shown name taken|ed Skills/kick.tres 's/^name = "Kick"/name = "Strike"/'
skill|rank numeral|ed Skills/kick.tres 's/^name = "Kick"/name = "Kick II"/'
skill|name over five words|ed Skills/kick.tres 's/^name = "Kick"/name = "Kick of the six long words"/'
skill|unknown tag|ed Skills/kick.tres 's/^tags = Array\[StringName\]\(\[/tags = Array[StringName]([&"zz_unheard", /'
skill|taps untagged|ed Skills/stun.tres 's/, &"taps"//'
skill|reaction untagged|ed Skills/interject.tres 's/&"reaction", //; s/, &"reaction"//'
skill|execute untagged|ed Skills/death.tres 's/&"execute", //; s/, &"execute"//'
skill|difficulty word|ed Skills/wildfire.tres 's/^difficulty = &"difficult"/difficulty = &"zz_impossible"/'
skill|item picks word|ed Items/gambeson.tres 's/^(name = .*)$/$1\npicks = &"zz_tricky"/'
skill|skill icon gone|rm Icons/Skills/kick.png Icons/Skills/kick.png.import
skill|unreachable skill|perl -pe 's/^name = "Kick"/name = "Zz Kick"/' Skills/kick.tres > Skills/zz_kick.tres && python3 Util/skill.py known-tags >/dev/null
skill|gist with a digit|ed Skills/kick.tres 's/^(name = "Kick")$/$1\ngist = "Kicks for 3"/'
skill|density undeclared|ed Skills/alluring.tres 's/^no_density = .*\n//'
skill|knob of 1|ed Skills/kick.tres 's/\{&"range": 0.5\}/{&"range": 1.0}/'
skill|behaviour does nothing|ed Behaviours/switcheroo.gd 's/^func apply\(/func zz_apply(/'
skill|behaviour says nothing|ed Behaviours/switcheroo.gd 's/^func describe\(/func zz_describe(/'
mechanic|enchanted and honed|ed Skills/kick.tres 's/^tags = Array\[StringName\]\(\[/tags = Array[StringName]([&"enchanted", &"honed", /'
mechanic|tag id not snake|ed Terrain/brainfog.tres 's/^tags = Array\[StringName\]\(\[&"brainfog", /tags = Array[StringName]([&"Fog ??", &"brainfog", /'
mechanic|tag without colour|ed Terrain/brainfog.tres 's/^tags = Array\[StringName\]\(\[&"brainfog", /tags = Array[StringName]([&"zz_uncoloured", &"brainfog", /'
mechanic|effect stat|ed Effects/stunned.tres 's/^stat = "helpless"/stat = "zz_helpless"/'
mechanic|property does nothing|ed Properties/aquatic.tres 's/^(effects|tags) = .*\n//g'
unit|unknown behaviour|ed Scenes/blinthe.tscn 's/^behaviour = &"timid"/behaviour = &"zz_moody"/'
unit|unknown also|ed Scenes/blinthe.tscn 's/^(behaviour = &"timid")$/$1\nalso = Array[StringName]([&"zz_moody"])/'
unit|unknown spec|ed Scenes/blinthe.tscn 's/^(behaviour = &"timid")$/$1\nspec = &"zz_lazy"/'
unit|no appearance|ed Scenes/blinthe.tscn 's/^appearance = .*\n//'
unit|no look|ed Scenes/blinthe.tscn 's/^look = .*\n//'
unit|no faction|ed Scenes/blinthe.tscn 's/^faction = .*\n//'
unit|slots overfull|ed Scenes/drone_scanner.tscn 's/^level = 6$/level = 1/'
item|bad slot|ed Items/gambeson.tres 's/^(name = .*)$/$1\nslot = "zz_hat"/'
item|bad rarity|ed Items/gambeson.tres 's/^(name = .*)$/$1\nrarity = "zz_unique"/'
item|unknown item tag|ed Items/gambeson.tres 's/&"padded"/&"padded", &"zz_unheard"/'
item|book fields off a book|ed Items/gambeson.tres 's/^(name = .*)$/$1\ntemper = &"flirty"/'
item|unknown temper|ed Items/applied_charizzmatics.tres 's/^temper = &"flirty"/temper = &"zz_moody"/'
item|no such god|ed Items/applied_charizzmatics.tres 's/^favours = &"eros"/favours = &"zz_nobody"/'
item|no such tree|ed Items/study_general_dancer.tres 's/^study = &"general_dancer"/study = &"zz_nothing"/'
item|emblem without scope|ed Items/concentrated_crest.tres 's/^scope = .*\n//'
item|bad scope|ed Items/concentrated_crest.tres 's/^scope = &"crest"/scope = &"zz_all"/'
item|armor lends no equipment|ed Items/gambeson.tres 's/^skills = .*\n//'
item|item icon gone|rm Icons/Items/gambeson.png Icons/Items/gambeson.png.import
tile|tile art gone|rm Tiles/foliage.png Tiles/foliage.png.import
EOF
)

flagged() {  # the files a check's output names, one per line: "Skills/kick.tres: ..."
	grep -oE '^[A-Za-z0-9_]+/[A-Za-z0-9_./]+\.(tres|tscn|gd|png|json)(:[0-9]+)?: ' | sed -E 's/(:[0-9]+)?: $//' | sort -u
}
py() { python3 "Util/$1.py" check 2>&1 | flagged; }
gd() { godot --headless --path . -s Util/forge_check.gd < /dev/null 2>&1 | flagged; }
ed() { perl -0pi -Mre=/m -e "$2" "$1"; }
fresh() { rsync -a --delete --exclude .git --exclude .godot --exclude '*.test.log' "$SRC"/ "$DST"/; }

mkdir -p "$DST"
[ -d "$DST/.godot" ] || rsync -a "$SRC/.godot" "$DST"/
fresh
cd "$DST" || exit 2
godot --headless --path . --import > /dev/null 2>&1
fail=0
for t in skill mechanic unit item tile; do
	p=$(py $t)
	[ -z "$p" ] || { echo "clean copy: $t.py check flags $(echo $p)"; fail=1; }
done
g=$(gd)
[ -z "$g" ] || { echo "clean copy: forge_check flags $(echo $g)"; fail=1; }
n=0; agree=0
while IFS='|' read -r tool what edit; do
	[ -z "$WANT" ] || [[ "$what" == *"$WANT"* ]] || continue
	n=$((n + 1))
	fresh
	eval "$edit" || { echo "FAIL $what: the edit didn't apply"; fail=1; continue; }
	p=$(py "$tool"); g=$(gd)
	if [ -n "$p" ] && [ "$p" == "$g" ]; then
		agree=$((agree + 1)); echo "ok   $what: $(echo $p)"
	else
		fail=1; echo "FAIL $what: $tool.py [$(echo $p)] forge_check [$(echo $g)]"
	fi
done <<< "$ROWS"
fresh
echo "parity: $agree of $n rows agree"
exit $fail
