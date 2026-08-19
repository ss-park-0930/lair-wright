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

## 9. Review checklist

- Is the rule in the correct domain?
- Does it depend on a stable port at a real boundary?
- Is mutable state separated from Resource definitions?
- Is an existing resolver or effect being duplicated?
- Can the rule run without a scene tree?
- Is randomness injected and reproducible?
- Are failure and boundary cases tested?
- Does a new content file pass ID and reference validation?
- Does the change preserve the legacy smoke test until migration completes?

## 10. Completion criteria for a feature

A feature is complete when:

- confirmed behavior is implemented;
- public contracts are documented;
- unit tests cover its domain rules;
- at least one integration scenario covers its real wiring;
- content validation passes;
- headless Godot validation passes;
- player-visible behavior has been manually exercised where relevant.
