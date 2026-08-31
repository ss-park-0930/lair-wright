# Architecture

## 1. Goals

The architecture must make it possible to:

- add characters, maps, stages, traps, skills, and rewards without editing unrelated systems;
- isolate bugs to a domain rule or adapter;
- run the exact gameplay simulation without rendering;
- replace Steam adapters with Android or iOS adapters without changing game rules;
- preserve the current prototype while the production structure is built incrementally.

## 2. Top-level structure

```text
res://
├─ app/
│  ├─ bootstrap/
│  └─ flow/
├─ shared/
│  ├─ api/
│  ├─ domain/
│  ├─ infrastructure/
│  └─ presentation/
├─ features/
│  ├─ characters/
│  ├─ battle/
│  ├─ dungeon/
│  ├─ defense_run/
│  ├─ facilities/
│  ├─ traps/
│  ├─ progression/
│  └─ rewards/
├─ platform/
│  ├─ steam/
│  ├─ android/
│  └─ ios/
├─ devtools/
│  └─ balance_lab/
├─ tests/
├─ docs/
└─ addons/
```

Each feature owns its scripts, scenes, and content:

```text
features/<feature>/
├─ api/                 # stable cross-domain contracts and snapshots
├─ domain/
│  ├─ contracts/
│  ├─ definitions/     # read-only Resource types
│  ├─ entities/        # mutable runtime state and aggregates
│  ├─ value_objects/
│  ├─ services/        # pure rules and policies
│  └─ events/
├─ application/
│  ├─ use_cases/
│  ├─ ports/
│  └─ dto/
├─ infrastructure/     # Resource catalogs and external implementations
├─ presentation/
│  ├─ scenes/
│  ├─ scripts/
│  └─ view_models/
└─ content/            # .tres, art, animation, and audio
```

## 3. Layer rules

```text
Presentation ─┐
Infrastructure ├─> Application ─> Domain ─> Shared Domain
Bootstrap ────┘

Other feature ─> Target feature api/ only
```

- `domain` contains rules and mutable game state, but no UI, files, platform APIs, or global node access.
- `application` coordinates use cases through domain objects and outbound ports.
- `infrastructure` implements catalogs, persistence, platform access, and Godot-specific loading.
- `presentation` converts input into commands and snapshots/events into visuals.
- `bootstrap` is the composition root. It creates concrete implementations and injects them.
- `api` is the only supported cross-feature entry point.

Interfaces are used at boundaries, not around every small class. Within one domain, immutable value objects and focused services may depend on concrete types.

## 4. Runtime flow

```text
Player or test agent
  -> Command port
  -> Application use case
  -> Domain simulation
  -> Domain events and snapshot
  -> Presentation or test report
```

The node tree is never the source of truth for battle positions, health, cooldowns, or progression. Nodes render a typed snapshot of domain state.

## 5. Interface strategy

Godot 4.7 abstract classes provide stable contracts. Contract names describe their role rather than using an `I` prefix:

- `RandomPort`
- `ClockPort`
- `BattleCommandPort`
- `CharacterCatalogPort`
- `SaveRepositoryPort`
- `PlatformAchievementPort`

RefCounted services receive dependencies in `_init()`. Scene nodes receive them through an explicit `configure()` call before they enter the tree. Domain code must not use a service locator.

## 6. Inheritance and composition

Inheritance is used for stable taxonomies:

```text
CharacterDefinition
├─ HeroDefinition
├─ MonsterDefinition
│  └─ NamedMonsterDefinition
├─ CaptiveDefinition
└─ InvaderDefinition

EffectDefinition
├─ DamageEffectDefinition
├─ HealEffectDefinition
├─ StatusEffectDefinition
├─ MovementEffectDefinition
└─ SummonEffectDefinition
```

Composition is used for capabilities that can coexist in many combinations:

- health;
- critical statistics;
- levels and experience;
- cooldowns;
- statuses;
- position and room assignment.

The codebase must not create subtype explosions such as `NamedFireCriticalTankMonster`. Content differences should normally be expressed through typed Resource definitions and reusable effects.

## 7. Core domain ownership

### Characters

Owns hero, monster-type, common monster, named monster, captive, and invader definitions; persistent monster individuals; per-individual statistic variance, mutations, ability loadouts, life stock, runtime combatant state; roles; elements; and character catalogs.

Content is grouped by character:

```text
features/characters/content/
├─ heroes/<character_id>/
├─ monsters/common/<character_id>/
├─ monsters/named/<character_id>/
├─ captives/<character_id>/
└─ invaders/<character_id>/
```


### Runtime unit model

`CharacterDefinition` describes persistent character content, while
`BattleUnitState` represents one participant instantiated for a battle. A battle
unit is not named after a species or recruitment source: humans, heroes, monsters,
captives, and invaders use the same runtime type. Its runtime faction is separate from
its definition ID so the same character type can participate as a defender, invader,
or neutral unit.

`BattleUnitState` composes typed health, location, action, and status states.
Optional attack, movement, blocking, reposition, progression, resource, escape, and
life-stock capabilities are added only when their rules are implemented. Presentation
state such as selected outlines, animation frames, hit-flash progress, particles, and
visual knockback never belongs to the domain unit. Battle presentation starts a hit
effect only after resolved damage above zero produces a completed damage event.

### Battle

Owns attack resolution, damage, critical hits, resistance, blocking, targeting, statuses, cooldowns, experience distribution, monster stage elimination, turn and wave battle state, and deterministic simulation stepping.

All damage sources use one `DamageResolver`; all critical checks use one `CriticalResolver`.

### Dungeon

Owns stage-authored grid maps; immutable, non-rotatable path-piece definitions with eight-direction connection masks; mutable path layouts; the path graph and route costs derived from placed pieces; pathfinding; line of sight; the mandatory hero guard point before the nest; fixed rooms; configurable room and facility slots; room-size and path-piece inventory limits; layout validation; automatic constraint repair; and stage-specific defense presets.

Path layout validation rejects dangling or one-sided connectors, out-of-bounds connections, disconnected entrances, and every route that can reach the nest without crossing the hero guard point. Dungeon exposes the resulting valid routes and costs through its API; it does not inspect enemy intelligence.

Dungeon visual themes are presentation-only Resources. `DungeonMapGraphDocument`
stores a stable `visual_theme_id`, `DungeonVisualThemeCatalog` resolves that ID,
and presentation injects the resulting `DungeonVisualThemeDefinition` into the
canvas renderer. The definition owns optional textures and color modulation for
the background, locked regions, path segments and junctions, rooms, facility
foundations, entrance, hero-guard room, and nest room. No texture or rendering fallback may
participate in graph validation, path cost, room capacity, facility activation,
or combat calculations.

Battle themes may opt into the structural excavation renderer. Battle presentation
converts its map snapshot into typed `DungeonExcavationGeometry` in map-cell coordinates.
`DungeonExcavationMaskRasterizer` unions that geometry into one binary
excavation mask, and `DungeonExcavationStructureRenderer` derives the floor lip,
inner edge, vertical wall face, and outer shadow only from the mask boundary. A path
node therefore opens only its authored directions; it never receives an all-direction
junction image. Structural colors are the required base layer. Theme textures and
decoration are optional presentation overlays added after topology is resolved.
The renderer keeps authored coordinates orthogonal while projecting wall height toward
the theme''s screen-space view direction. It returns separate rear-shadow, floor, and
front-wall textures so battle actors can render between the floor and the near wall,
while editor grids and selection feedback remain above all three structural layers.

The interactive map-editor canvas never invokes the excavation rasterizer or creates
structural GPU textures. It uses a stable orthogonal schematic: plain background,
grid, direction-accurate path strokes, room footprints, and marker circles. The
selected visual-theme ID remains authored metadata for battle presentation. This
separation keeps repeated placement, deletion, undo, and schematic redraws independent
of battle-rendering cost.
The map editor exposes an explicit battle-preview action. That action snapshots the
current document and converts it through `MapBattlePreviewGeometryBuilder`. A stable
signature over the resulting geometry and all shader-visible theme settings identifies
an entry in a bounded least-recently-used render cache. On a cache miss, a worker
thread rasterizes only the binary excavation mask; it never creates Godot rendering
resources. The main thread uploads the completed mask once and
`DungeonQuarterViewGpuExcavationRenderer` derives terrain, grid, floor, lip, and wall
colors in a canvas-item shader. This avoids GDScript per-pixel composition, repeated
whole-mask boundary scans, and synchronous popup blocking while retaining the existing
48-pixel source-cell resolution. The popup displays localized loading feedback until
the worker result is ready.
`DungeonBattleRoomFootprint` is a presentation-only adapter: it preserves every room's
authored center and runtime footprint while giving a one-unit room a minimum 1.5-cell
battle excavation silhouette. The mask rasterizer rounds room corners, and the GPU
wall pass bevels isolated boundary endpoints. Neither adjustment changes graph
connectivity, pathfinding coordinates, room capacity, or combat occupancy.
The renderer uses an orthographic quarter-view projection, keeps the unexcavated
terrain on the upper plane, and lowers the traversable floor. The entrance arrow and
room-capacity labels are presentation overlays. Hero-guard and nest rooms add
centered 2×2-cell objective-room rectangles to the mask and use shield and treasure
overlays instead of H/N circles.
Closing the preview does not attach rendering to editor redraws; reopening an unchanged
document and theme reuses the cached GPU result.
Each visual theme may tune the screen-space horizontal shear without changing map or
combat coordinates. Wide maps use this presentation-only angle to keep their long
axis close to horizontal and use more of the available viewport width.

Authored maps are stored as typed `DungeonMapGraphDocument` resources. A document contains stable node IDs, outer path-grid positions, node kinds, non-rotatable path-piece IDs for traversable node kinds, room capacity and absolute quarter-cell anchor for room nodes, typed room-entrance connections, a typed tile-buff palette, typed `DungeonMapTileBuffSetDocument` records, generated graph edges, unlock metadata, and map-modifier IDs. Each tile-buff set owns one outer-grid coordinate and several typed `DungeonMapTileBuffDocument` entries. Every entry stores a buff ID and one stable `DungeonMapTileBuffType` value: ally-beneficial, ally-harmful, enemy-beneficial, or enemy-harmful. This keeps multiple mixed buffs on one tile without an untyped dictionary and leaves individual buff definitions free to own duration and stacking rules. Room and facility nodes are not path-piece nodes; in particular, a room never receives an implicit crossroads piece. Room capacity is restricted to 1, 3, or 5. `RoomFootprint` defines the shared 2×2 subgrid conversion, capacity footprint size, legacy anchor fallback, map-boundary rule, and overlap test. `RoomPlacementClearancePolicy` enforces one subcell of clearance between room rectangles and between a room and every visible path segment, while exempting the terminal segment whose endpoint is the explicit port of that connected room. `RoomPlacementPlanner` is the single path-replacement rule: it removes every path node whose visible segment enters a new room's strict interior, repairs surviving external paths, and creates typed room entrances. `RoomPathConnectionPolicy`, `RoomPathContactPolicy`, `RoomAdjacencyPolicy`, and `RoomPathBridgePolicy` own the explicit and derived room connections. `DungeonMapGraphBuilder` accepts room-backed terminal arms, treats derived room adjacency as a valid entrance, validates tile-buff palette IDs, bounds, categories, duplicate entries, and empty sets, and validates required routes on the rebuilt typed document graph. Path placement and deletion run the same policies on temporary documents before committing. Room movement is not an authoring operation; rooms are deleted and placed again when their position changes.

The entrance is a terminal-layer node with no path-piece ID and one explicit `marker_connection_direction`. It may share a coordinate with a separately authored path node. `PathMarkerConnectionPolicy` resolves the adjacent path coordinate, adds or removes its reciprocal arm during authoring, and exposes the terminal port to validation. Hero-guard and nest remain distinct semantic node kinds but are authored as fixed-capacity three-unit room nodes. They use `room_entrance_connections`, room adjacency, path replacement, clearance, and the shared four-passage limit exactly like ordinary rooms. `DungeonObjectiveRoomFootprint` supplies their centered footprint and `ObjectiveRoomPlacementPolicy` rejects out-of-map, facility-zone, and overlapping placements. The editor prevents a second node of either objective kind; graph validation independently rejects duplicate objective nodes. Capacity-zero objective nodes remain readable only as a legacy terminal format for existing resources.

Facility nodes occupy dedicated non-path cells. `FacilityPathConnectionPolicy` recognizes only adjacent path ports whose authored direction enters the facility cell. A disconnected facility remains placeable but inactive; the battle-start flow must use the policy's inactive-position report to show a localized confirmation warning. The graph builder rejects path overlap, treats active facility-backed ports as valid terminals, and derives facility-path edges. The editor uses the same policy for active/inactive rendering, contact markers, and path-overlap prevention.

Each authored map may expose one typed `dedicated_facility_zone` rectangle. Facility definitions decide whether they require that region; `FacilityPathConnectionPolicy` enforces the requirement without restricting ordinary facilities. The authoring validator rejects regions outside the map, and the canvas renders the region as a background layer. The prototype map reserves its two leftmost columns.

`devtools/map_editor/` is a release-excluded authoring UI over this document format. It starts with a valid room-free lattice, a left-side entrance, and separate three-unit-footprint hero-guard and nest objective rooms on the right. A top-level tab separates the existing path authoring tools from map-cell buff authoring. The buff tab uses a viewport-clamped four-step dialog that selects category and effect before accepting separate nonnegative integer flat and percentage values plus nonnegative integer active-duration and cooldown values in seconds. Percentage is bounded to 100, both value fields cannot be zero, and zero duration means permanent and forces cooldown to zero. Ally categories omit movement-speed effects. `TileBuffAuthoringDefinition` converts that typed selection to a deterministic versioned ID, reconstructs it after loading, and reads the previous prototype ID formats. A per-map buff-list entry selects the current brush, shows its applied-cell percentage over the full map grid, independently toggles that buff's editor-only visibility, and exposes an overflow menu. Each entry uses a two-line effect/value and target/cycle summary. The overflow edit action reuses the authoring dialog with every field populated, replaces the versioned ID and category on all existing tile references in one undoable transaction, and preserves selection and editor visibility. If the replacement ID already exists, palette and per-tile duplicates are merged deterministically. Confirmed removal reports the applied-tile count and deletes the palette entry plus every matching tile entry in one undoable transaction. `MapEditorPaletteStyle` gives path and buff tools a shared high-contrast selected border. The active brush renders at full opacity while other visible buffs are subdued. Hovering previews addition by default and switches to red removal feedback while Ctrl is held. Re-selecting the active entry clears the brush and restores every visible buff to full opacity. A fixed inspector remains visible across both authoring tabs. Direct path-mode selection inspects a path cell or the room under the exact subcell pointer, while the buff-cell inspection mode disables painting and selects a single cell. `TileBuffInspectionCollector` returns typed items and aggregates each buff's overlapping source-tile count for a selected room; `TileBuffDetailsCard` renders the shared icon, effect/value, target/cycle, and source count without duplicating effect formatting. `TileBuffVisualDefinition` combines direction, line pattern, color, and border pattern; `TileBuffPatternRenderer` shares that rendering between list previews and map cells and creates deterministic fallback styles for authored and uncatalogued saved IDs. `TileBuffIconRenderer` adds a stat glyph, explicit increase/decrease sign, beneficial/harmful fill, and ally/enemy border. The canvas lays every visible chip into a deterministic wrapping grid inside its tile and uses the same icon in brush and list previews. A pointer stroke always adds across visited cells unless Ctrl was held at stroke start; a Ctrl stroke removes until release. The first real mutation creates the stroke's single undo snapshot, so traversing only unchanged cells produces no history entry. The path tab's square node list combines selection-and-edit, an entrance marker plus hero-guard and nest objective-room nodes, facilities, 1/3/5 rooms, the full-node eraser, the disconnected-path eraser, and fixed-orientation path pieces. Authored nodes cannot be moved; changing a position requires erasing and placing the node again. Alt temporarily activates selection-and-edit, while Ctrl temporarily activates the full-node eraser and restores the previous tool when released. Full-node deletion previews and commits share `MapNodeDeletionPlanner`, so adjacent path shapes and room passages change identically. If an entrance and a path occupy the same cell, hit-testing prioritizes the entrance and deleting it preserves the underlying and adjacent path documents unchanged. Removing an off-path entrance instead removes the adjacent path arm owned by that entrance. Objective rooms replace covered path interiors and expose ordinary room ports. Right-click never deletes a node; it only removes an explicitly hit passage or cancels an in-progress passage/marker edit. Switching palette tools commits an unconnected entrance node to the document instead of deleting it. Hero-guard and nest palette entries are disabled while that objective kind already exists. Path and room placement previews use the same validation policies as commits. Undo snapshots cover placement, connection changes, deletion, erasure, buff-list changes, and tile-buff strokes. Invalid drafts may be saved but cannot be promoted to playable content.

Runtime tile-effect evaluation uses typed cycle state and a room-level same-effect priority policy. An expired effect may reactivate after cooldown only while its target remains covered by the source tile or room. A room tile covers every occupant of the matching target category. For each matching target-category, stat, and increase-or-decrease group, the room selects one definition lexicographically by greatest source-tile count, strongest signed percentage, and strongest signed flat value. Beneficial values rank toward the greatest positive value; harmful values rank toward the lowest negative value. The selected definition is shared by all matching occupants, and its flat-plus-percentage delta is calculated from each recipient's stats before any tile effects. Increase and decrease groups coexist, so the winning buff and winning debuff may both affect one recipient.

While room-passage editing is active, clicking another room changes both the blue selection outline and the active passage target to that room, even if the previous room was waiting for a path target. Whole-cell red outlines come only from graph validation. `RoomPlacementPlanner` reconciles newly derived room adjacency before commit by removing a stored room-path connection on the same port and rejecting any unrelated entrance that the placement would invalidate.

`RoomPathBridgePolicy` recognizes a real path center shared by opposite ports of rooms separated by two subcells. It materializes typed room-path entrances to that node before graph rebuilding, and `RoomAdjacencyPolicy` then omits every competing direct edge for that room pair, so an authored cross path has precedence and connects both rooms plus its vertical arms at one shared intersection. Without a bridge, adjacency evaluates every perimeter-port pair whose segment points outward from both rooms, accepts an actual Euclidean length of at most two subcells, and chooses minimum distance followed by maximum directional alignment. This preserves center ports for aligned rooms while allowing close staggered rooms to connect through their nearest corners. `DungeonMapGraphDocument.room_passage_suppressions` stores symmetric typed room-pair exclusions. Both derived adjacency and path bridging honor these exclusions; right-clicking either passage representation removes both room-side links as one undoable edit without deleting an unrelated vertical path node. Right-clicking the path node itself while room editing is active instead removes the path, detaches every bridge-covered room port, and allows direct room adjacency to be derived again.

### Battle route assignment

Battle owns the per-enemy route assignment policy. It consumes valid routes and costs from Dungeon, guarantees route coverage when a wave contains enough enemies, and uses the injected `RandomSource` plus enemy intelligence to bias—but never force—selection toward shorter routes. A selected route is stored in enemy runtime state and is not reconsidered unless it becomes invalid.

### Defense Run

Owns the unbounded roguelike defense run, six-stage invasion cycles, stage and invasion-option selection, context-valid random stage missions, guaranteed stage-clear mana, stage turns, tactical and strategic maintenance transitions, hero rally opportunity, difficulty growth, gold and mana carried across stages, voluntary settlement, defeat, and transition flow.

### Facilities

Owns defense-run-specific facility slots, facility definitions, independently built facility instances, per-instance skill-tree state, construction, timed research, resource-based research acceleration, and facility effects exposed through its public API.

Duplicate facility types are valid. Identity and progression belong to each built instance rather than to the facility type, so two forges can select different skill-tree branches. Dungeon owns the authored slot locations; Facilities owns what is built in those slots.

### Traps

Owns trap definitions, activation conditions, duration, cooldown, capacity, effects, and runtime trap state.

### Progression

Owns battle levels, mastery, evolution, character-rank permissions, meta unlock points, starting-supply unlocks and loadout limits, named-monster ownership, and level caps.

### Rewards

Owns treasure goblins, treasure cards, life-restoration and resurrection rewards, capture rewards, capturable named-invader events, persuasion requirements, and named-monster ticket rewards. It requests character and progression changes through their public APIs.

## 8. Resource and state separation

Definitions are editor-authored and read-only at runtime:

- `CharacterDefinition`
- `MonsterTypeDefinition`
- `MutationDefinition`
- `AbilityDefinition`
- `TrapDefinition`
- `FacilityDefinition`
- `FacilitySkillDefinition`
- `MapDefinition`
- `StageDefinition`
- `StageTurnDefinition`
- `WaveDefinition`
- `InvasionOptionDefinition`
- `StageMissionDefinition`
- `StartingSupplyDefinition`

Mutable state is held separately:

- `CombatantState`
- `MonsterIndividualState`
- `MonsterLifeState`
- `BattleState`
- `RoomState`
- `FacilityState`
- `FacilityResearchState`
- `StageState`
- `StageTurnState`
- `DefenseRunState`

Loaded Resources may be shared through Godot's resource cache. Mutating a definition can therefore affect every consumer and is prohibited.

## 9. Platform boundary

Steam, Android, and iOS implementations live behind stable ports. Achievements, cloud saves, local saves, entitlements, analytics, and platform-specific lifecycle behavior must not appear in domain code.

## 10. Migration from the prototype

The current `scripts/main.gd` remains a runnable reference until replacement tests establish parity.

1. Add shared ports and typed domain primitives.
2. Add character definitions and runtime state.
3. Move damage, critical, blocking, targeting, and difficulty rules.
4. Add deterministic battle simulation and scenario tests.
5. Move dungeon, room, and stage rules.
6. Build new presentation scenes over snapshots.
7. Compare new and legacy smoke results.
8. Remove legacy code only after verified parity.

### Current migration status

Completed in the first integrated slice:

- Shared random source port and seeded/Godot RNG adapters
- Typed critical, damage, and difficulty rules
- Character role, immutable definition, mutable combat state, and catalog port
- Prototype defender creation, health, level, experience, reposition, and attack damage now use the typed character domain
- The live prototype and balance tests use the same difficulty and damage services
- Typed dungeon-map, room-slot, facility-slot, and invasion-route definitions
- First 24×15 grid map catalog with six room slots, four facility slots, and three routes
- Map validation for orthogonal edges, bounds, route continuity, and mandatory hero-guard traversal
- The live prototype now renders and simulates routes from the shared map definition
- Non-rotatable path-piece definitions for straight, diagonal, corner, T-junction, orthogonal/diagonal crossing, and 16 diagonal-to-cardinal transitions; empty cells provide path blocking
- Eight-direction path-layout connection validation and deterministic intelligence-weighted route assignment
- Typed graph authoring documents with automatically derived edges and `.tres` round-trip support
- Release-excluded grid map editor with path and 1/3/5 room palettes, hover placement preview, dotted 2×2 cell guides, single-node non-room movement, deletion, undo, validation, save, and load operations

The authoring mode selector, including map properties, is hosted in a fixed-width left sidebar. Switching among path, tile-buff, and map-property panels changes only the sidebar content; the center canvas geometry and fixed-width right inspector remain stable. The right inspector owns the always-visible validation result above the selected-area buff cards. Unlock cost and legacy map modifier IDs remain document compatibility fields but are not edited by the map-properties panel.

Designed map candidates are created by `DesignedDungeonMapCandidateFactory` in the dungeon authoring infrastructure. The factory produces only typed `DungeonMapGraphDocument` data and is kept separate from both the editor UI and the runtime map catalog. The generator validates each document before saving it as authoring content, and the authoring test suite rejects candidates whose shortest entrance-to-nest route is near-straight.

Still owned by `scripts/main.gd` and scheduled for later slices:

- Enemy definitions and runtime state
- Target selection, blocking orchestration, and battle clock
- Hero skills and reusable effects
- Traps, mutable room state, waves, stage-turn definitions, and additional stage content
- UI construction and battlefield drawing
