# Repository development rules

These rules apply to the whole repository.

## Source of truth

- `docs/GAME_DESIGN.md` contains confirmed game design only.
- Do not add proposals or undecided numbers to the game design document.
- Record engineering rules in `docs/DEVELOPMENT_GUIDE.md`, architecture in `docs/ARCHITECTURE.md`, and balance-test rules in `docs/BALANCE_TESTING.md`.

## Architecture

- Organize production code by domain under `features/`, with layers inside each domain.
- Dependency direction is `presentation/infrastructure -> application -> domain`.
- Cross-domain code may depend only on the target domain's `api/` contracts.
- Domain code must not access UI nodes, `/root`, autoloads, platform SDKs, files, or wall-clock time.
- Use typed abstract `*Port`, `*Repository`, and `*Catalog` classes at real boundaries. Do not create interfaces for every class.
- Use inheritance for stable taxonomies and effect strategies. Prefer composition for health, critical hits, levels, statuses, and other combinable capabilities.
- Keep custom inheritance at three levels or fewer, excluding Godot engine base classes.
- Definitions are read-only `Resource` objects. Mutable runtime values belong in typed State objects.
- Do not use untyped `Dictionary` objects for new domain state or public contracts.
- Do not add gameplay rules to autoloads.

## Godot and GDScript

- Target Godot 4.7.1 and statically typed GDScript.
- Use `snake_case` for folders, files, functions, and variables.
- Use `PascalCase` for classes, node names, and enum types.
- Use `UPPER_SNAKE_CASE` for constants and enum values.
- Name signals in the past tense, such as `unit_died` and `stage_started`.
- Prefix private members and private helper methods with `_`.
- Use `##` documentation comments for public contracts and non-obvious rules.
- Every player-facing string must use a localization key. Domain and content data store `StringName` keys; only presentation code calls `tr()`.
- Add both English and Korean entries to `localization/game.csv` for every new key. Never add hard-coded display text to gameplay scripts.

## Testing

- Real gameplay and automated tests must use the same domain simulation.
- Inject randomness and use explicit seeds in tests.
- A balance change requires a focused unit or scenario test and the existing smoke suite.
- Prefer range assertions and paired same-seed A/B comparisons over exact golden numbers.
- Balance reports must identify the stage, difficulty, seed range, loadout, and agent policy.
- Run `tests/i18n_test.gd` whenever display text or content names change.
- Keep the legacy prototype runnable until the replacement reaches verified feature parity.

## Change discipline

- Keep each class focused on one responsibility.
- Re-evaluate files around 300 lines or classes with more than 10 public methods.
- Do not duplicate damage, critical, blocking, targeting, pathing, or difficulty calculations.
- Do not delete or rewrite the legacy prototype until replacement tests cover the behavior being removed.
