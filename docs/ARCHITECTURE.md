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

### Battle

Owns attack resolution, damage, critical hits, resistance, blocking, targeting, statuses, cooldowns, experience distribution, monster stage elimination, turn and wave battle state, and deterministic simulation stepping.

All damage sources use one `DamageResolver`; all critical checks use one `CriticalResolver`.

### Dungeon

Owns stage-authored grid maps; immutable, non-rotatable path-piece definitions with eight-direction connection masks; mutable path layouts; the path graph and route costs derived from placed pieces; pathfinding; line of sight; the mandatory hero guard point before the nest; fixed rooms; configurable room and facility slots; room-size and path-piece inventory limits; layout validation; automatic constraint repair; and stage-specific defense presets.

Path layout validation rejects dangling or one-sided connectors, out-of-bounds connections, disconnected entrances, and every route that can reach the nest without crossing the hero guard point. Dungeon exposes the resulting valid routes and costs through its API; it does not inspect enemy intelligence.

Authored maps are stored as typed `DungeonMapGraphDocument` resources. A document contains stable node IDs, outer path-grid positions, node kinds, non-rotatable path-piece IDs for traversable node kinds, room capacity and absolute quarter-cell anchor for room nodes, typed room-entrance connections, generated graph edges, unlock metadata, and map-modifier IDs. Room and facility nodes are not path-piece nodes; in particular, a room never receives an implicit crossroads piece. Room capacity is restricted to 1, 3, or 5. `RoomFootprint` defines the shared 2×2 subgrid conversion, capacity footprint size, legacy anchor fallback, map-boundary rule, and overlap test. `RoomPlacementClearancePolicy` enforces one subcell of clearance between room rectangles and between a room and every visible path segment, while exempting the terminal segment whose endpoint is the explicit port of that connected room. `RoomPlacementPlanner` is the single path-replacement rule: it removes every path node whose visible segment enters a new room's strict interior, repairs surviving external paths, and creates typed room entrances. `RoomPathConnectionPolicy`, `RoomPathContactPolicy`, `RoomAdjacencyPolicy`, and `RoomPathBridgePolicy` own the explicit and derived room connections. `DungeonMapGraphBuilder` accepts room-backed terminal arms, treats derived room adjacency as a valid entrance, and validates required routes on the rebuilt typed document graph. Path placement, deletion, and single-node movement run the same policies on temporary documents before committing. Room movement is not an authoring operation; rooms are deleted and placed again when their position changes.

Entrance, hero-guard, and nest nodes are marker-layer nodes with no path-piece ID and one explicit `marker_connection_direction`. They may share a coordinate with a separately authored path node, render in a final overlay above every path, and never create or replace a path implicitly. `PathMarkerConnectionPolicy` resolves the adjacent path coordinate, adds or removes its reciprocal arm during authoring, and exposes the marker-backed terminal port to validation. A marker is valid only when that adjacent path and reciprocal arm exist.

Facility nodes occupy dedicated non-path cells. `FacilityPathConnectionPolicy` recognizes only adjacent path ports whose authored direction enters the facility cell. A disconnected facility remains placeable but inactive; the battle-start flow must use the policy's inactive-position report to show a localized confirmation warning. The graph builder rejects path overlap, treats active facility-backed ports as valid terminals, and derives facility-path edges. The editor uses the same policy for active/inactive rendering, contact markers, and path-overlap prevention.

Each authored map may expose one typed `dedicated_facility_zone` rectangle. Facility definitions decide whether they require that region; `FacilityPathConnectionPolicy` enforces the requirement without restricting ordinary facilities. The authoring validator rejects regions outside the map, and the canvas renders the region as a background layer. The prototype map reserves its two leftmost columns.

`devtools/map_editor/` is a release-excluded authoring UI over this document format. It starts with a valid room-free lattice, a left-side entrance, and the hero guard immediately before the right-side nest. Its square node list combines selection-and-edit, E/H/N markers, facilities, 1/3/5 rooms, the disconnected-path eraser, and fixed-orientation path pieces. The canvas keeps at most one selected node. Alt temporarily activates selection-and-edit; Alt-drag can move one non-room node and uses a typed preview document, while rooms cannot start a drag. Switching palette tools commits an unconnected E/H/N marker to the document instead of deleting it; explicit right-click cancellation still removes a provisional marker. Path and room placement previews use the same validation policies as commits. Undo snapshots cover placement, connection changes, deletion, erasure, and permitted single-node moves. Invalid drafts may be saved but cannot be promoted to playable content.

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

Still owned by `scripts/main.gd` and scheduled for later slices:

- Enemy definitions and runtime state
- Target selection, blocking orchestration, and battle clock
- Hero skills and reusable effects
- Traps, mutable room state, waves, stage-turn definitions, and additional stage content
- UI construction and battlefield drawing
