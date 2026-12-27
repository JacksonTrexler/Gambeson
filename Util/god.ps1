# god - run / debug Gambeson outside the Godot editor.   (gun = god run, gebug = god debug)
#
#   god [run]  [godot args]   run the main scene        god --scene res://Scenes/Battle.tscn
#   god debug  [godot args]   terminal debugger (-d)    god debug -b res://unit.gd:42 --debug-collisions
#   god editor                open the editor
#   god import                re-import assets / class_name cache after editing outside the editor
#   god test                  import, then run every Tests/*_test.gd headless
#   god build <kind> --recipe <file>  replay a recipe headless and add the thing to the game (skill, effect, item, terrain, unit, setpiece, journey; --agent, --role R, --tree T --after S, --to <dir>)
#   god build <kind>          a builder: skill, unit, scenario, ui or icon (Scenes/Builders/; icon: the pixel editor on a skill picked), or crucible (the hub of the forges)
#   god tile Bog green wet glowy [--on-turn-end poison] [--on-step W] [--agent] [--to <dir>]  a tile said in words (TileOps), then Add to game; god tile words [verb]: the verbs
#   god map Moat paint stone 3,4-8,4 stamp shrine 10,2 [--agent] [--to <dir>]  a map said in verbs (WorldOps); god piece the same for a set piece; god map|piece words [verb]
#   god sound                 the Sound Lab: audition, shape, review and export sounds (Scenes/SoundLab/)
#
# Everything after the command goes straight to Godot (see `godot --help`); args after ++ go to the game.
# Set GODOT_BIN to use a specific Godot build (e.g. the .NET one for C#). Bash version: Util/god.

$root = Split-Path -Parent $PSScriptRoot
if (-not (Test-Path "$root\project.godot")) { Write-Host "No project.godot in $root" -ForegroundColor Red; exit 1 }

$godot = $env:GODOT_BIN
if (-not $godot) {
    # The *_console.exe build keeps output (and the -d prompt) in this terminal.
    $godot = (Get-Command 'Godot*_console.exe', 'godot' -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1).Source
}
if (-not $godot) { Write-Host 'Godot not found on PATH; set $env:GODOT_BIN' -ForegroundColor Red; exit 1 }

$cmd = 'run'
$rest = @($args)
if ($rest.Count -and $rest[0] -notlike '-*' -and $rest[0] -ne '++') { $cmd, $rest = $rest[0], @($rest | Select-Object -Skip 1) }

# .godot/ is gitignored, so a fresh clone needs one import before assets load, and a script or asset
# added or changed outside the editor (a pull, a merge) leaves the class_name cache stale: parse errors
# like 'Could not find type "Modifiers"'. Re-import when anything is newer than the last import's stamp.
$stamp = "$root\.godot\god-import.stamp"
function Test-Stale {
    if (-not (Test-Path $stamp)) { return $true }
    $since = (Get-Item $stamp).LastWriteTime
    $skip = '\\(\.[^\\]*|docs|Util)(\\|$)'
    [bool](Get-ChildItem $root -Recurse -File -Include *.gd, *.tscn, *.tres, *.png, *.svg, project.godot |
        Where-Object { $_.FullName.Substring($root.Length) -notmatch $skip -and $_.LastWriteTime -gt $since } | Select-Object -First 1)
}
function Invoke-Import { & $godot --headless --path $root --import @args; if ($LASTEXITCODE -eq 0) { New-Item $stamp -ItemType File -Force | Out-Null } }
if ($cmd -in 'run', 'debug', 'build', 'sound', 'tile', 'map', 'piece' -and (Test-Stale)) { Write-Host 'god: re-importing (files changed since the last import)'; Invoke-Import *> $null }

switch ($cmd) {
    'run'    { & $godot --path $root @rest }
    'build'  {
        $kind, $more = $rest[0], @($rest | Select-Object -Skip 1)
        if ($more -contains '--recipe' -or $more -contains '--say') { & $godot --headless --path $root -s res://Util/recipe.gd -- $kind @more; exit $LASTEXITCODE }  # replay a forge's recipe, Add to game, no screen
        if ($kind -notin 'skill', 'unit', 'scenario', 'ui', 'icon', 'crucible') { Write-Host 'god build: skill, unit, scenario, ui, icon or crucible' -ForegroundColor Red; exit 1 }
        $scene = if ($kind -eq 'crucible') { 'Forges/crucible' } else { "Builders/${kind}_builder" }
        & $godot --path $root --scene "res://Scenes/$scene.tscn" @more
    }
    'tile'   {
        if ($rest[0] -eq 'words') { & $godot --headless --path $root -s res://Util/recipe.gd -- terrain --words @($rest | Select-Object -Skip 1); exit $LASTEXITCODE }
        & $godot --headless --path $root -s res://Util/recipe.gd -- tile @rest; exit $LASTEXITCODE
    }
    { $_ -in 'map', 'piece' } {
        if ($rest[0] -eq 'words') { & $godot --headless --path $root -s res://Util/recipe.gd -- $cmd --words @($rest | Select-Object -Skip 1); exit $LASTEXITCODE }
        & $godot --headless --path $root -s res://Util/recipe.gd -- $cmd @rest; exit $LASTEXITCODE
    }
    'bundle' { & $godot --headless --path $root -s res://Util/recipe.gd -- bundle @rest; exit $LASTEXITCODE }  # wt4-share: Bundle.cli
    'sound'  { & $godot --path $root --scene res://Scenes/SoundLab/sound_lab.tscn @rest }
    'debug'  { & $godot --path $root -d @rest }
    'import' { Invoke-Import @rest }
    'test'   { Invoke-Import *> $null; & $godot --headless --path $root -s res://Tests/run.gd @rest }
    'editor' { Start-Process ($godot -replace '_console', '') -ArgumentList (@('-e', '--path', "`"$root`"") + $rest); exit 0 }
    default  { Get-Content $PSCommandPath -TotalCount 14 | ForEach-Object { $_ -replace '^# ?', '' }; exit [int]($cmd -ne 'help') }
}
exit $LASTEXITCODE
