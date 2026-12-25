#!/bin/sh
# Runs Util/ui_check.gd (see its header). On Linux with no display, it starts a virtual one big enough for every size
# (3440x2532), with the Compatibility renderer (no GPU needed). On a Mac, a borderless window flashes through the sizes.
# GODOT: the Godot binary (default godot).
cd "$(dirname "$0")/.." || exit 1
GODOT=${GODOT:-godot}
if [ "$(uname)" = "Linux" ] && [ -z "$DISPLAY" ] && command -v xvfb-run >/dev/null; then
	exec xvfb-run -a -s "-screen 0 3600x2600x24" "$GODOT" --path . --rendering-method gl_compatibility -s Util/ui_check.gd -- "$@"
fi
exec "$GODOT" --path . -s Util/ui_check.gd -- "$@"
