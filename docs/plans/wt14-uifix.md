# wt14-uifix
Cards: ws-party-checkbox (?963), wt-share-folder (?962).

## Calls
- [T1] CheckBox looked invisible: theme had no CheckBox icons, default icons vanished on the dark Button box. Fixed in `Scenes/UI/theme.tres` (CheckBox icons from `Icons/UI/checkbox_*.png` 16px: off, on, off_disabled, on_disabled; CheckBox font and icon colours = Button's). Shared: every unchecked box reads (Party, Arena, Bioforge).
- [T2][taste] Disabled boxes keep a light edge (150,156,174) so the capped Party list still shows its empty boxes; the label stays dim.
- [T1] tap-small / text-small on Party (portrait): left. Only portrait/touch sizes, all from the 480x270 design drawn at 2x (F292, known); no shared knob smaller than the global font/size scale. Not a Party-only fix.
- [T2][taste] Share menu: two more entries, "Export folder" and "Import folder…" beside the file ones (no sentences); same `Bundle.export_bundle(..., folder)` / `import_bundle` as `god bundle`. Folder import uses a FileDialog in dir mode.

## Tests
`bundle_test.test_share_menu_folder_form_is_the_cli_path`: stub tab -> `export_current(true)` makes the .gworld.d with the CLI's manifest, file form still a file, `import_from(folder)` writes content. Mutation: export_current ignoring `folder` -> 2 failures; reverted.

## Shots
before `.ui-check/before/party-wide.png`, after `.ui-check/after/party-wide.png` (worktree).
