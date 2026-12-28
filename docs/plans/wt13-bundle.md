# wt13-bundle (?945 wt-bundle-folder)
Folder form of the world bundle: `<id>.gworld.d/` = manifest.json + files/<kind>/<id>.tres + art/<kind>/<id>.png. Bundle.export_bundle(.., folder=true), Bundle.import_bundle(file|folder), `god bundle export --folder`. Help line in worldforge.md.
## Calls
- [T1] D5 default (tiles travel as bundle files) kept; folder is the same content, read into the file's data and run through check().
- [T1] Folder paths rebuilt from kind/id and compared to the manifest's `file`; any other spelling refused ("isn't allowed").
- [T2][taste] No new Share menu item (no visible control change); CLI/API only. Folder name `.gworld.d`.
## Tests
Tests/bundle_test.gd test_folder_form_matches_file_form (table: file/folder import same files, file->folder->file data equal, 4 escape paths refused).
Mutation: disabling the path-equality check -> test fails; reverted.
