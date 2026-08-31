# Development Guide

## 1. Target

- Godot 4.7.1
- Statically typed GDScript
- Compatibility renderer
- Steam first, with platform adapters for Android and iOS

## 2. Naming

| Item | Convention | Example |
|---|---|---|
| folders and files | `snake_case` | `damage_resolver.gd` |
| classes and nodes | `PascalCase` | `DamageResolver` |
| functions and variables | `snake_case` | `resolve_damage()` |
| private members | `_snake_case` | `_random` |
| booleans | `is_`, `has_`, `can_`, `should_` | `is_alive` |
| constants | `UPPER_SNAKE_CASE` | `MAX_CRITICAL_CHANCE` |
| enum type | `PascalCase` | `DamageType` |
| enum member | `UPPER_SNAKE_CASE` | `MAGICAL` |
| signals | past-tense `snake_case` | `unit_died` |
| data definition | `*Definition` | `MonsterDefinition` |
| mutable state | `*State` | `MonsterState` |
| calculation rule | `*Resolver`, `*Policy`, `*Service` | `CriticalResolver` |
| boundary contract | `*Port`, `*Repository`, `*Catalog` | `SaveRepositoryPort` |
| transported data | `*Request`, `*Result`, `*Snapshot` | `BattleSnapshot` |

Stable content IDs use a namespaced lowercase form, such as `hero.ember_queen`, `monster.named.gatekeeper_grom`, and `stage.split_cavern`. Display text uses localization keys rather than IDs or hard-coded Korean strings.

## 3. GDScript ordering

Use this order inside a script:

1. `@tool`
2. `@abstract`
3. `class_name`
4. `extends`
5. class documentation
6. signals
7. enums
8. constants
9. exported variables
10. public variables
11. private variables
12. `@onready` variables
13. built-in callbacks
14. public methods
15. private methods

## 4. Type and data rules

- Type all parameters, return values, members, and collections.
- Do not introduce untyped dictionaries as domain state or public DTOs.
- Use value objects for groups of values that have validation or meaning.
- Keep definitions immutable after loading.
- Validate IDs and numeric ranges at construction or scenario-build time.
- Return explicit Result objects for expected failures; reserve assertions for programming errors and violated invariants.
- Do not silently repair domain state except in an explicitly named repair policy such as `LayoutAutoAdjuster`.

## 5. Dependency rules

- Import only in the allowed dependency direction.
- Cross-feature imports must target `api/`.
- Domain code cannot call Node APIs, load files, access platform SDKs, or create its own random generator.
- Presentation sends commands; it does not modify domain state directly.
- Infrastructure converts external data into typed definitions or DTOs.
- Bootstrap owns concrete object creation and wiring.

## 6. Reuse rules

- New damage sources must use `DamageResolver`.
- New critical-capable attacks must use `CriticalResolver`.
- New movement must use dungeon path and relocation policies.
- New difficulty scaling must use `DifficultyPolicy`.
- New skills should compose reusable targeting, trigger, and effect definitions before adding custom code.
- New characters should use shared runtime state and actor presentation unless they require truly unique behavior.

## 7. Signals and events

- Use direct method calls for commands.
- Use domain event records for completed domain facts.
- Use Godot signals to notify presentation or scene owners.
- The owner of two objects wires their relationship.
- Do not create a global gameplay event bus.

## 8. Diagnostics

Battle diagnostics include:

- `run_id`;
- `stage_id`;
- difficulty;
- wave index;
- simulation time;
- random seed;
- entity and source IDs.

Random seeds and input commands must be sufficient to reproduce an automated battle. Logs must distinguish domain calculations, application flow, presentation, and infrastructure failures.

## 9. Internationalization

- Every string visible to a player uses an uppercase `SCREAMING_SNAKE_CASE` translation key.
- Domain definitions store `StringName` keys such as `CHAR_ROCK_JAW`; they never store translated display text.
- Presentation code resolves keys through `tr()` immediately before display.
- Every key must have both `en` and `ko` values in `localization/game.csv`.
- Parameterized messages keep their `%s`, `%d`, and `%f` placeholders compatible across every locale.
- `tests/i18n_test.gd` verifies catalog completeness at runtime and rejects Korean display literals in gameplay scripts.

## 10. Review checklist

- Is the rule in the correct domain?
- Does it depend on a stable port at a real boundary?
- Is mutable state separated from Resource definitions?
- Is an existing resolver or effect being duplicated?
- Can the rule run without a scene tree?
- Is randomness injected and reproducible?
- Are failure and boundary cases tested?
- Does a new content file pass ID and reference validation?
- Are all new player-facing strings translated in English and Korean?
- Does the change preserve the legacy smoke test until migration completes?

## 11. Completion criteria for a feature

A feature is complete when:

- confirmed behavior is implemented;
- public contracts are documented;
- unit tests cover its domain rules;
- at least one integration scenario covers its real wiring;
- content validation passes;
- headless Godot validation passes;
- player-visible behavior has been manually exercised where relevant.

## 12. Dungeon map editor

Run `tools/run_map_editor.ps1` to open the release-excluded graph editor. The editor starts with a valid 24×15 map and supports:

- separate path-authoring and tile-buff tabs without changing the existing path palette behavior;
- typed map-cell buff sets containing several `DungeonMapTileBuffDocument` entries, each classified as beneficial or harmful to allies or enemies, plus a persisted per-map buff palette;
- multi-select catalog addition, list-based brush selection, editor-only visibility toggles, and shared direction/line/color/border previews;
- viewport-clamped buff dialogs and overflow-menu removal that clears the palette and all matching tiles as one undoable transaction;
- click-and-drag tile-buff strokes that always add unless Ctrl was held at stroke start, with Ctrl strokes removing until release and one undo snapshot only when a stroke changes data;
- a room-free default lattice with the entrance on the left and separate three-unit-footprint hero-guard and nest objective rooms on the right;
- path, entrance, hero-guard room, nest room, ordinary room, and facility nodes selected directly from one palette without a separate kind selector or placement mode;
- one square, label-free node list containing a selection-and-edit tool, entrance, hero guard, nest, facility, 1/3/5 rooms, a disconnected-path eraser, and 42 directly placeable path pieces, including four fixed-orientation diagonal-to-cardinal junctions such as `>-`; the eight one-arm endpoint definitions remain load-compatible but are hidden from authoring;
- path strokes receive a round center join derived from their rendered width, preventing visible seams where multiple arms meet;
- the disconnected-path eraser targets an invalid red neighbor cell, previews every affected source path without mutating the document, and removes only the arms entering that cell on left-click;
- room nodes store capacity and an absolute quarter-cell anchor but no implicit path piece;
- one-, three-, and five-unit rooms occupy 1×1, 2×2, and 3×3 outer grid cells respectively;
- room placement and movement require one subcell (half an outer grid cell) of clearance from every room and visible path segment and show an invalid hover preview in red;
- a selected room palette item remains active after placement so the same room size can be placed repeatedly; select the room again through selection-and-edit or temporary Alt selection before editing its path passages;
- `RoomAdjacencyPolicy` searches every outward-facing perimeter-port pair and chooses the shortest Euclidean passage of at most two subcells, breaking equal-distance ties by the strongest alignment between passage and both port directions; aligned rooms therefore retain center-to-center cardinal passages, staggered nearby rooms can use their closest corners, and a `(2, 2)` diagonal gap remains rejected because its shortest passage exceeds one outer cell;
- `RoomPathBridgePolicy` gives a real path node in the one-cell gap priority over derived room adjacency and attaches both facing room ports to that shared path node; a cross piece at the midpoint is therefore valid and makes its horizontal room passages and vertical path arms one semantic and visual intersection;
- right-clicking either a direct room-room passage or one half of a shared-path room bridge removes the entire pair passage and records a typed `RoomPassageSuppressionDocument`; direct adjacency and bridge auto-connection both honor the suppression, while undo restores it;
- clicking a different room while room-passage editing is active switches the selected outline and passage editor to that last-clicked room, including while a path target is pending;
- a red outline around the complete room footprint is validation feedback rather than selection feedback; automatic adjacency replaces any obsolete stored room-path passage occupying the same port so valid adjacent placements do not retain a false validation error;
- placing a room over a path center or half-cell-offset across adjacent centers uses `RoomPlacementPlanner` to remove every path whose visible segment enters the room interior, repair the surviving external arms, and convert them into explicit room passages; room-backed terminal arms are valid in graph validation and protected from the disconnected-path eraser;
- placement hit testing uses the raw pointed grid cell rather than snapping back to a room whose enlarged footprint is under the pointer, preventing a new room preview or click from silently repositioning and overlapping that existing room;
- room replacement additionally requires an exact quarter-cell anchor match; sharing only the same outer grid cell never bypasses overlap validation or replaces the existing room;
- after selecting an existing room for passage editing, select one of its eight perimeter ports and then the exact target path node; a stored room-path connection or derived room-room adjacency creates a room graph edge, and additional entrances must use unused ports;
- a room passage extends exactly one subcell (half an outer cell) from the chosen port, and the canvas highlights only path nodes whose visible segment contains that contact point;
- `RoomPathContactPolicy` runs only for a newly placed, replaced, or moved path and creates typed entrances at every exactly touched free room port whose path piece has a room-facing arm before clearance validation; on replacement it compares the previous and next masks and removes a typed room entrance when its former room-facing arm disappears. Loading a document does not run this authoring action, so a passage the user explicitly removed stays removed;
- after a port is chosen, its filled marker remains visible until the target is chosen; committed passages render before room fills so every path stays behind the room;
- a room can be selected directly regardless of the active palette tool; cyan-outlined empty ports start passage addition, red-outlined ports are unavailable, clicking a filled-blue room-path port removes that stored passage, and a filled-blue derived room-room port is updated by moving or removing either room;
- right-clicking a committed room-passage stroke removes only that typed entrance connection; elsewhere during room entrance selection it cancels only the current passage attempt or closes passage editing and always keeps the room; nodes are deleted only through the full-node eraser or Delete/Backspace selection action; when an entrance overlaps a path, deletion targets and removes the entrance first without changing the underlying or adjacent path; deleting an off-path entrance also removes only the adjacent path arm owned by that entrance; objective rooms are erased and reconciled through the same room-deletion path as ordinary rooms;
- paths render below rooms regardless of creation order, while committed room passages use the same beige stroke and width as ordinary paths; cyan and red markers are reserved for editing previews;
- room-capacity labels render after entrance overlays and use a dark outline, keeping the number legible near cyan connectors;
- the entrance remains a path-piece-free terminal node with one explicit eight-direction road connection and is restricted to the outermost map cells; hero-guard and nest are fixed-capacity three-unit room nodes using ordinary room placement, explicit room entrances, adjacency, and the shared four-passage limit; only one of each objective kind may be placed, and they render above paths with shield and treasure glyphs instead of H/N circles;
- path placement is rejected when it violates room clearance or invalidates a stored room entrance, except that an arm ending at the explicit port of its connected room is a valid clearance and terminal contact; full-node erasure may leave an invalid draft for subsequent repair; rooms without at least one valid entrance fail document validation;
- path-piece structural validation still checks bounds, reciprocal arms, dangling terminals, and marker contacts on the tile layout, while required entrance-to-guard-to-nest reachability runs on the rebuilt typed document graph so room-path and room-room edges are valid route segments; facilities are excluded as route intermediates;
- facilities occupy path-free cells, may be placed while inactive, become active when at least one adjacent path port aims at the facility, and display valid contacts with cyan markers;
- `DungeonMapGraphDocument.dedicated_facility_zone` stores the map-authored facility-only rectangle; the prototype uses the two leftmost columns, the canvas renders it below the grid, and facility definitions that require it call `FacilityPathConnectionPolicy.can_place_at(..., true)` while ordinary facilities remain unrestricted by the zone;
- a non-empty dedicated facility zone must stay inside the map bounds and survives typed document duplication and resource save/load;
- path hover preview derives auto-connection changes on a temporary document and shows the selected piece plus every changed neighbor translucently;
- left-click places; the selection-and-edit tool reopens ordinary-room, entrance, hero-guard-room, or nest-room passage editing; holding Alt temporarily shows and uses that tool without losing the previous palette selection and changes the cursor to the selection arrow; authored nodes cannot be moved; room ports without an exact path-segment candidate are red and ignore input; room placement continues with a valid perimeter-port click and exact-path click; right-click never deletes a node and only removes an explicitly hit passage or cancels an in-progress passage/terminal edit; the full-node eraser or holding Ctrl previews and deletes a node, with Ctrl release restoring the previous tool; changing palette tools keeps an unconnected terminal on the map; Delete/Backspace deletes the selected node; Ctrl + mouse wheel zooms; and Ctrl + Z undoes; modifier input changes the canvas cursor to selection or eraser feedback;
- the shortcut reference uses a smaller font inside its own fixed-height vertical scroll area, so it cannot expand into or beyond the node-list layout;
- clicking the active palette item again clears the placement selection and hover preview; clicking another item switches selection normally;
- select-then-left-click placement and direct palette-to-grid drag-and-drop placement;
- reciprocal auto-connection: adding a piece grows the matching neighbor branch and removing it restores the neighbor's remaining shape;
- a translucent map-cell preview of the selected path piece, room, or facility before placement;
- a faint outer path grid with a dotted 2×2 room-placement subgrid; room hover and placement snap to the pointed quarter-cell;
- single-node selection with no additive multi-selection;
- authored nodes cannot be moved and must be erased and placed again to change position;
- Alt input takes priority over room-port editing and temporarily activates selection-and-edit;
- automatic selection cleanup when selected tiles are deleted directly or as a side effect of an edit;
- initial fit to the available editor width, full-node erasure, Ctrl + mouse-wheel zoom, and button or Ctrl+Z undo for map edits;
- automatic edge rebuilding from reciprocal eight-direction connectors;
- live disconnected-path, dangling-connector, and hero-bypass validation;
- typed `.tres` save and load.

The editor saves draft `DungeonMapGraphDocument` resources. Saving does not mean the map is valid. A map may enter production content only after `DungeonMapGraphBuilder.validate()` succeeds and the authoring document is compiled into an immutable runtime definition. Do not hand-edit graph edges; they are generated data.

`DesignedDungeonMapCandidateFactory` creates the manually authored layout studies documented in `docs/MAP_LAYOUT_RESEARCH.md`. Run `tools/generate_designed_map_candidates.gd` headlessly to regenerate the validated resources under `content/dungeon/maps/candidates`; these files are map-editor candidates and are not added to the runtime stage catalog automatically.

### Dungeon visual-theme assets

- Store source PNGs under `assets/dungeon/visual_themes/<theme_name>/` and the typed theme Resource under `content/dungeon/visual_themes/`.
- A theme folder follows the slots documented in `assets/dungeon/visual_themes/README.md`; omitted optional textures must use renderer fallbacks.
- The visual-theme catalog discovers valid `.tres` definitions in the content directory; adding a set must not require a catalog code change.
- Build and verify structural excavation before authoring theme images. An excavation-enabled theme configures corridor width, wall height, floor, lip, wall-face, inner-shadow, and outer-shadow colors; path and room images must not determine openings or connectivity.
- Quarter-view themes keep graph and pointer coordinates orthogonal. Configure a nonzero screen-space projection direction; wall height controls the extrusion distance. Draw rear shadow and floor before occupants, draw the front wall after occupants, and keep authoring overlays above every structural pass.
- Do not run excavation-mask rasterization in the interactive map-editor canvas. The editor is a topology tool and must use direction-accurate primitive strokes and flat room footprints; it authors `visual_theme_id` without previewing battle-only depth or texture layers.
- Generate the quarter-view battle preview only from its explicit toolbar action. Use a document snapshot, project the floor by the theme's configured shallow wall depth, and never refresh the preview from hover, placement, deletion, or undo callbacks. Cache completed previews by a stable geometry-and-theme signature in a bounded LRU cache.
- Rasterize a cache-miss preview mask on a worker thread and show localized loading feedback immediately. Worker code may create typed geometry and byte masks only; create `ImageTexture`, `ShaderMaterial`, and every other rendering resource on the main thread.
- Keep the battle projection's horizontal shear in the visual-theme definition. Its X basis stays horizontal so the top and bottom edges remain parallel; only the left and right edges lean. Do not shear graph, pointer, pathfinding, or combat coordinates.
- Keep battle-preview mask rasterization at 48 source pixels per map cell. Derive floor, lip, wall, shadow, and grid appearance in the GPU shader from the uploaded binary mask rather than scanning or composing every output pixel in GDScript. Theme art may replace or overlay each material without changing topology.
- Author battle corridors wide enough to carry readable unit sprites. Wall depth and corridor width are independent theme parameters; prefer a large source render with shallow walls, then scale the composed battle view down for the active camera.
- Keep a one-unit room's authored and combat footprint at 1×1 cells, but expand its battle-only excavation silhouette to a centered minimum of 1.5×1.5 cells, clamped inside the map. Rasterize room silhouettes with a 0.14-cell corner radius and bevel isolated full-depth wall endpoints in the GPU shader so room/path junctions do not produce one-pixel vertical spikes.
- Add hero-guard and nest objective rooms to excavation geometry through the same room rectangle and passage conversion used by three-unit rooms. Keep their semantic node kinds and singleton validation separate, and draw their identifying shield and treasure glyphs as floor overlays.
- Encode only an entrance's outward excavation stroke with the boundary-opening mask value. The GPU shader must continue that value through the projection margin so no outward end wall appears, retain the opening's lower/front wall face, and leave ordinary paths and rooms touching the map boundary closed. Draw the entrance as a floor-projected arrow pointing along its inward road connection instead of a raised circular marker.
- Integrate new battle sprites with dungeon projection in an independent `devtools` scene before replacing production battle visuals. Reuse `DungeonMapDefinition` routes and the battle-preview renderer; presentation demos must not alter combat timing, damage, targeting, or `main.tscn`.
- The geometry builder must use the same path definitions and room-connection policies as validation. Rasterize each path arm only from its center to its own cell boundary, then union adjacent arms, room footprints, explicit room passages, and derived room adjacency before deriving walls from the final boundary.
- Treat path-segment and junction textures as legacy fallback slots. New excavation themes may overlay floor, wall, and decoration textures only after the structural mask is complete, and an overlay must never visually open a direction absent from the graph.
- Author assets as orthographic top-down images without embedded player-facing text. Transparent modular sprites must preserve alpha.
- Keep map topology and gameplay metadata out of image filenames and pixels. The graph document stores only `visual_theme_id`.
- Register a new theme through `DungeonVisualThemeCatalog`, add both English and Korean display-name keys, and cover catalog loading with the dungeon authoring test.
