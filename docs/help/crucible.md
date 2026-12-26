# Crucible

The Crucible is where content is made. Walk to the anvil on the back wall of Home, or run `./gforge` (`Util/god build crucible`).

## The forges
- **Skillforge** makes skills, statuses and their icons.
- **Worldforge** makes tiles, set pieces and maps.
- **Soulforge** makes units: stats, skills, persona and look.
- **Allforge** makes equipment and items, and how they look worn.
- **Journeyforge** makes journeys and the ways to play that start them.
- **Sound Lab** auditions and shapes sounds into cues (see Sounds). It opens in place.
- **Bioforge** poses and animates folk figures and paints armour on them. It shows only in a run from the source.
- **UI builder** shows only in a run from the source.

All of them share one kit: marks, tabs, drafts, undo and keys (see Builders). A dimmed tile with a lock is not open to you yet; a run from the source opens everything.

## Recent drafts
Under the tiles are the last five drafts of any forge, newest first, each named with its forge. Press one to open that forge on it.
## In the editor
The Crucible plugin (`addons/forges`) adds a Crucible screen to the Godot editor. It plays the forges there and saves into the project's own folders, then has the file system scan them. An agent's work through it is marked with ??.

## From a terminal
`Util/god build <kind>` opens a forge's screen: `skill`, `unit`, `scenario`, `ui`, `icon` or `crucible`. `Util/god build <kind> --recipe <file>` replays a saved recipe headless and adds the thing to the game (skill, effect, item, terrain), as Add to game would. `./gsound` opens the Sound Lab.

## Keys and pad
- Arrow keys or the d-pad move between tiles; **Enter** or **A** opens one.
- **Esc** or **B** goes back to Home, to the anvil. Each forge's Back returns here.
