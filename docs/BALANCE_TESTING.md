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
- player-agent policy.

Invalid IDs, unavailable rooms, exceeded room limits, and incompatible loadouts fail during scenario construction.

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

### Expedition batches

Run all six stages, checkpoints, progression, and resource spending.

### Content smoke tests

Load and execute every character, trap, skill, stage, and reward at least once.

## 6. Required metrics

### Run and stage

- clear rate;
- clear or defeat time;
- nest-health mean and percentiles;
- leak count by wave and enemy type;
- mana earned, spent, and remaining;
- relocation count and cost.

### Character

- damage and damage per occupied slot;
- healing, shielding, and buff contribution;
- damage received and survival time;
- enemies blocked and total block time;
- expected and observed critical rate;
- level curve and unlock timing.

### Trap and skill

- trigger count and uptime;
- targets per activation;
- damage and control duration;
- contribution per cooldown and per mana;
- paired clear-rate and nest-health delta.

### Special content

- treasure-goblin appearance, escape, and kill rates;
- treasure-card contribution;
- named-ticket drop validation;
- named-monster uplift over a comparable common monster.

Reports include mean, minimum, maximum, and P10/P50/P90 where meaningful.

## 7. Assertions

- Assert ranges and invariants rather than exact long-run totals.
- Use identical seed sequences for A/B comparisons.
- Keep expected ranges beside the scenario test so failures explain the intended balance.
- Store reports for analysis, but do not make large JSON snapshots the only regression oracle.
- Automated balance tests detect regressions and outliers; human playtests decide whether interaction and pacing are fun.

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
│  └─ expeditions/
└─ regression/
```

## 9. Developer balance lab

A later `devtools/balance_lab/` scene will select content, difficulty, seed, iterations, and agents; run a single visible battle or a headless batch; compare A/B scenarios; and display the required metrics. It is excluded from release navigation and cannot contain a separate combat implementation.
