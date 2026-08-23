# Balance Testing Guide

## 1. Principle

The real game and automated tests must use the same `BattleSimulation`. Tests configure the same typed `BattleSetup` that the preparation screen produces. Test-only combat formulas and duplicated simulations are prohibited.

## 2. Battle setup

A scenario can specify:

- stage ID;
- difficulty from 1 to 100;
- random seed;
- hero ID;
- optional named-monster ID;
- monsters, levels, evolution, and room placement;
- traps and room placement;
- active and passive skills with levels;
- room sizes and defense presets;
- placed path pieces and available path-piece counts;
- stage construction-point limit and the final path, facility, and trap allocation;
- route-influence zones, zones actually traversed, and effects carried into the next stage;
- enemy groups, group intelligence, invasion-momentum definitions, escape triggers, and carried dungeon-map effects;
- player-agent policy.

Invalid IDs, unavailable rooms, exceeded room, path-piece, or construction-point limits, disconnected paths, hero-guard bypasses, and incompatible loadouts fail during scenario construction.

## 3. Determinism

- Randomness enters through `RandomPort`.
- A single run records one initial seed.
- Simulation advances with an explicit fixed delta.
- UI animation time does not affect results.
- A report records the seed and every accepted command needed for replay.

## 4. Test agents

- `NoActionAgent`: takes no battle actions.
- `BasicDefenseAgent`: uses obvious relocations and active skills.
- `RouteAwareAgent`: reacts to announced routes.
- `CounterBuildAgent`: follows an explicit counter strategy.
- `ScriptedAgent`: executes commands at exact times or conditions.

An agent receives only the same public battle snapshot and commands available to the player. It cannot mutate domain state.

## 5. Test levels

### Unit tests

Test damage, critical hits, blocking, cooldowns, effects, room limits, and difficulty calculations in isolation.

### Micro scenarios

Run a small room with a few combatants to measure one monster, trap, skill, or interaction.

### Paired A/B scenarios

Compare a control and candidate with identical seed sequences. Use these for hero, named-monster, monster, trap, and skill strength.

### Stage batches

Run one stage over many seeds and report clear rate and distributions.

### Defense-run batches

Run one or more six-stage invasion cycles, tactical and strategic maintenance, invasion choices, progression, attrition, rally use, and resource spending. Long-run tests stop at an explicit stage or cycle limit even though the game mode itself is unbounded.

### Content smoke tests

Load and execute every character, trap, skill, stage, and reward at least once.

## 6. Required metrics

### Run and stage

- clear rate;
- clear or defeat time;
- hero-health mean and percentiles;
- hero deaths, rally consumption, and final reached stage;
- leak count by wave and enemy type;
- mana earned, spent, and remaining;
- guaranteed stage-clear mana, mission bonus, and strategic actions affordable after each stage;
- relocation count and cost.
- route usage by enemy intelligence tier, path length, and wave;
- invalid path-edit rejection and path-piece usage by type.
- construction-point allocation to path edits, facilities, and traps;
- route-influence-zone traversal and next-stage effect activation;
- enemy-group size, cohesion, route split, and arrival spread;
- invasion momentum at each room entry, healing or mana recovery, and every granted stat modifier;
- escape attempts, escape successes, denied escapes, and resulting dungeon-map effects on later invasions;

### Character

- damage and damage per occupied slot;
- healing, shielding, and buff contribution;
- damage received and survival time;
- enemies blocked and total block time;
- expected and observed critical rate;
- level curve and unlock timing.
- monster life loss, stage elimination, reserve substitution, and permanent-death rate;
- outcome distributions by maximum-life tier, mutation, and individual ability loadout.

### Trap and skill

- trigger count and uptime;
- targets per activation;
- damage and control duration;
- contribution per cooldown and per mana;
- paired clear-rate and hero-health delta.

### Special content

- treasure-goblin appearance, escape, and kill rates;
- treasure-card contribution;
- life-restoration and resurrection usage and survival contribution;
- named-ticket drop validation;
- named-monster uplift over a comparable common monster.
- capturable named-invader appearance, capture, persuasion, and recruitment rates.
- stage-mission generation validity, completion rate, reward contribution, and incompatible-condition rejection.

Reports include mean, minimum, maximum, and P10/P50/P90 where meaningful.

## 7. Assertions

- Assert ranges and invariants rather than exact long-run totals.
- Use identical seed sequences for A/B comparisons.
- Keep expected ranges beside the scenario test so failures explain the intended balance.
- Store reports for analysis, but do not make large JSON snapshots the only regression oracle.
- Automated balance tests detect regressions and outliers; human playtests decide whether interaction and pacing are fun.
- Route tests use explicit seeds, verify every valid route receives enemies when the wave is large enough, and compare low- and high-intelligence path-length distributions without requiring exact random totals.
- Construction-point tests compare direct, long-detour, facility-heavy, and trap-heavy layouts with the same stage and seed set, and report whether one allocation dominates across unrelated enemy compositions.
- Construction-point validation counts each path coordinate that differs from the stage baseline once, including removed coordinates and shapes changed by automatic connections. It separately sums facility and trap construction-point costs and never charges for room size, monster placement, or automatically created room-to-room passages.
- Path changes cost one construction point per coordinate that differs from the stage baseline. Content tests fail when a facility or trap has no declared construction-point cost or declares a cost below two.
- Route-influence tests verify that merely connecting an unused route does not activate a zone, a traversed zone activates only once, and its disclosed effect is applied to the next selected stage.
- Group-route tests verify normal groups contain three to five members, preserve their declared cohesion behavior, distribute across valid routes, and allow only declared low-intelligence behavior to split individual members.
- Invasion-momentum tests compare direct and long routes with identical seeds, verify momentum rises only during actual road movement, respects each enemy's cap, and applies only the recovery and stat effects declared by that enemy type.
- Escape tests verify disclosed triggers, removal from the active wave after a successful escape, absence of kill rewards, interruption by defeat or suppression, and exact application of the declared dungeon-map effect to later waves, turns, or stages.

## 8. Test framework structure

```text
tests/
├─ framework/
│  ├─ scenarios/
│  ├─ agents/
│  ├─ runners/
│  ├─ reports/
│  └─ assertions/
├─ balance/
│  ├─ difficulty/
│  ├─ heroes/
│  ├─ monsters/
│  ├─ named_monsters/
│  ├─ traps/
│  ├─ skills/
│  └─ treasure_goblin/
├─ scenarios/
│  ├─ micro/
│  ├─ stages/
│  └─ defense_runs/
└─ regression/
```

## 9. Developer balance lab

A later `devtools/balance_lab/` scene will select content, difficulty, seed, iterations, and agents; run a single visible battle or a headless batch; compare A/B scenarios; and display the required metrics. It is excluded from release navigation and cannot contain a separate combat implementation.
