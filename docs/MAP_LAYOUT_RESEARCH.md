# Dungeon map layout research

This document records reference analysis for map-authoring candidates. It does not confirm gameplay policy or balance numbers.

## References reviewed

- *巣作りドラゴン* layout screenshots and strategy examples show a fixed entrance and final dragon room connected through area-specific construction slots. Waiting rooms, traps, prisons, and support rooms give successive sections of the route different jobs rather than merely decorating one shortest corridor.
  - https://www.moyu.moe/patch/3759/introduction
  - https://isereal.blog120.fc2.com/blog-entry-69.html
  - https://blog.livedoor.jp/p-6806241/archives/4642474.html
  - https://bokusatsu.com/dragon.htm
- *Legend of Keepers* always places the master last and derives strategy from the ordering of monster, trap, and spell rooms. This supports a readable sequence of defense fronts even when the exact room order varies.
  - https://legendofkeepers.fandom.com/wiki/Dungeon
  - https://gigazine.net/gsc_news/en/20210429-legend-of-keepers
- *KeeperRL* recommends deliberate rectangular rooms and corridors and warns against sealing every valid invasion route. This supports editable, readable path geometry rather than an opaque maze.
  - https://miki151.github.io/keeperrl_wiki/Quick_Start_Walkthrough/

## Extracted layout principles

1. The entrance-to-objective shortest route must itself pass through several meaningful defense fronts. Optional loops cannot compensate for a dominant straight corridor.
2. A bend is useful when it changes room frontage, ranged sight lines, or the value of a junction. Decorative bends that do not affect decisions are avoided.
3. Branches should rejoin before the final guard area. The hero guard and nest remain readable final objectives rather than one branch among many.
4. Parallel routes need similar travel lengths but different room frontage so enemy intelligence and player placement can change which route is dangerous.
5. The base map remains sparse enough for rooms, facilities, path-piece items, and tile effects to materially alter it.
6. Candidate resources are original layouts derived from these principles, not copies of a reference screenshot.

## Candidate intent

- **Folded Front**: one long alternating route. It is the clearest baseline for measuring the value of successive tank, damage, and recovery rooms.
- **Twin Galleries**: symmetric upper and lower approaches with a middle crossover, followed by one shared bent final corridor. It tests route prediction and split deployment.
- **Spiral Bulwark**: a long outer coil ending at a central guard and nest. It tests ranged coverage across nearby but topologically distant corridors without letting the final approach cross the outer route.
