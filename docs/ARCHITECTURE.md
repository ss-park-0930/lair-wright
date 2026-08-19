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
│  ├─ expedition/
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

Owns hero, common monster, named monster, captive, and invader definitions; runtime combatant state; base statistics; roles; elements; and character catalogs.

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

Owns attack resolution, damage, critical hits, resistance, blocking, targeting, statuses, cooldowns, experience distribution, battle state, and deterministic simulation stepping.

All damage sources use one `DamageResolver`; all critical checks use one `CriticalResolver`.

### Dungeon

Owns graph maps, pathfinding, line of sight, rooms, room-size limits, layout validation, automatic constraint repair, and defense presets.

### Expedition

Owns the six-stage run, stage schedule, wave definitions, difficulty policy, mana carried across stages, checkpoints, and transition flow.

### Traps

Owns trap definitions, activation conditions, duration, cooldown, capacity, effects, and runtime trap state.

### Progression

Owns battle levels, mastery, evolution, meta unlocks, named-monster ownership, and level caps.

### Rewards

Owns treasure goblins, treasure cards, capture rewards, and named-monster ticket rewards. It requests progression changes through progression's public API.

## 8. Resource and state separation

Definitions are editor-authored and read-only at runtime:

- `CharacterDefinition`
- `AbilityDefinition`
- `TrapDefinition`
- `MapDefinition`
- `StageDefinition`
- `WaveDefinition`

Mutable state is held separately:

- `CombatantState`
- `BattleState`
- `RoomState`
- `StageState`
- `ExpeditionState`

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
