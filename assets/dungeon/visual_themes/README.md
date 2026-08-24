# Dungeon visual theme assets

Each theme lives in its own folder and is referenced by one
`DungeonVisualThemeDefinition` resource under `content/dungeon/visual_themes/`.
The gameplay graph stores only the theme ID. Textures never participate in path,
room, facility, or combat validation.

The catalog discovers every valid `.tres` file in
`content/dungeon/visual_themes/` at startup. Adding a set therefore requires one
new asset folder, one typed theme Resource, and its English/Korean display-name
key; it does not require editing the catalog source.

## Asset slots

- `background.png`: low-contrast top-down floor or cavern backdrop without authored paths.
- `locked_region.png`: optional overlay for an unavailable expansion region.
- `path_segment.png`: broad transparent horizontal corridor with a quiet movement center; the renderer rotates and crops its transparent padding according to the theme Resource.
- `path_junction.png`: transparent widened center cap that hides joins between segments.
- `room.png`: transparent square room frame and floor, scalable to room sizes.
- `facility.png`: transparent scalable foundation for facility footprints.
- `entrance.png`: optional entrance marker.
- `hero_guard.png`: optional final-guard marker.
- `nest.png`: transparent nest marker.

Optional textures fall back to the map editor's debug drawing. All art must be
orthographic top-down, contain no player-facing text, and keep important details
readable at the minimum map zoom. Corridor art uses its physical width, shadow,
crop, and junction-scale settings to remain distinct from the floor. A bright
readability guide is an authoring fallback, not the final path appearance.
Runtime filtering remains nearest-neighbor.
