extends Control

enum Phase { PREPARATION, BATTLE, CHECKPOINT, VICTORY, DEFEAT }

const REFERENCE_DIFFICULTY := 35

const ROOM_SIZES := [
	{"name_key": &"ROOM_SIZE_SMALL", "capacity": 3, "front": 1, "back": 2},
	{"name_key": &"ROOM_SIZE_MEDIUM", "capacity": 5, "front": 2, "back": 3},
	{"name_key": &"ROOM_SIZE_LARGE", "capacity": 9, "front": 4, "back": 5},
]

const TRAPS := [
	{"name_key": &"TRAP_NONE", "duration": 0.0, "cooldown": 0.0, "capacity": 0, "color": Color("#596273")},
	{"name_key": &"TRAP_SPIKE_PLATE", "duration": 0.25, "cooldown": 4.0, "capacity": 3, "color": Color("#e7b657")},
	{"name_key": &"TRAP_STICKY_SWAMP", "duration": 3.0, "cooldown": 9.0, "capacity": 4, "color": Color("#71c88b")},
	{"name_key": &"TRAP_FLAME_JET", "duration": 2.5, "cooldown": 8.0, "capacity": 5, "color": Color("#ff744d")},
]

const ROLE_COLORS := {
	CharacterRole.Type.TANK: Color("#65a6ff"),
	CharacterRole.Type.MELEE: Color("#ff7b68"),
	CharacterRole.Type.HEALER: Color("#69dca1"),
	CharacterRole.Type.ARCHER: Color("#f5ca64"),
	CharacterRole.Type.MAGE: Color("#b993ff"),
}

const BG := Color("#0c1018")
const PANEL := Color("#171d2a")
const PANEL_LIGHT := Color("#222b3d")
const INK := Color("#ecf1f8")
const MUTED := Color("#92a0b5")
const GOLD := Color("#f0bf61")
const DANGER := Color("#ff6e67")
const ACCENT := Color("#66d0bc")

class BattlefieldView:
	extends Control
	var controller: Node

	func _draw() -> void:
		controller.draw_battlefield(self)

	func _gui_input(event: InputEvent) -> void:
		controller.on_battlefield_input(event)


var phase: Phase = Phase.PREPARATION
var tactical_pause := false
var pause_during_skill_choice := true
var difficulty := REFERENCE_DIFFICULTY
var stage_index := 1
var max_stage := 2

var mana := 24
var command_points := 10
var command_max := 12
var nest_hp := 15
var nest_max_hp := 15

var hero_level := 1
var hero_xp := 0
var hero_next_xp := 12
var pending_normal_choices := 0
var pending_special_choices := 0
var hero_skill_levels: Dictionary = {}
var roar_cooldown := 0.0
var global_damage_bonus := 0.0
var checkpoint_damage_bonus := 0.0
var trap_cooldown_multiplier := 1.0
var checkpoint_trap_multiplier := 1.0
var healing_bonus := 0.0
var kill_mana_bonus := 0.0

var rooms: Array[Dictionary] = []
var defenders: Array[CharacterCombatState] = []
var enemies: Array[Dictionary] = []
var enemy_serial := 0
var selected_defender := -1
var defender_hitboxes: Dictionary = {}
var room_hitboxes: Dictionary = {}

var wave_index := -1
var spawn_queue: Array[String] = []
var spawn_timer := 0.0
var spawn_interval := 1.0
var wave_delay := 1.2
var spawn_route_cursor := 0
var stage_elapsed := 0.0
var total_kills := 0
var stage_kills := 0
var active_uses := 0
var moves_made := 0

var rng := RandomNumberGenerator.new()
var character_catalog: CharacterCatalog
var dungeon_map_catalog: DungeonMapCatalog
var dungeon_map_definition: DungeonMapDefinition
var difficulty_scaler := DifficultyScaler.new()
var damage_resolver: DamageResolver

var map_nodes: Array[Vector2] = []
var map_edges: Array[Vector2i] = []
var room_nodes := PackedInt32Array()
var room_name_keys: Array[StringName] = []
var facility_slot_positions: Array[Vector2i] = []
var facility_slot_name_keys: Array[StringName] = []
var entrance_node := 0
var hero_guard_node := -1
var nest_node := -1

var battlefield: BattlefieldView
var status_label: Label
var hero_label: Label
var intel_label: Label
var hint_label: Label
var toast_label: Label
var start_button: Button
var active_button: Button
var skill_button: Button
var difficulty_slider: HSlider
var difficulty_label: Label
var room_size_buttons: Array[Button] = []
var trap_buttons: Array[Button] = []
var overlay: PanelContainer
var overlay_content: VBoxContainer


func _ready() -> void:
	rng.randomize()
	dungeon_map_catalog = PrototypeDungeonMapCatalog.new()
	dungeon_map_definition = dungeon_map_catalog.get_definition(PrototypeDungeonMapCatalog.FIRST_MAP_ID)
	var map_validation := DungeonMapValidator.new().validate(dungeon_map_definition)
	assert(map_validation.is_valid(), "prototype dungeon map is invalid: %s" % [map_validation.get_errors()])
	initialize_map_runtime_data()
	character_catalog = PrototypeCharacterCatalog.new()
	damage_resolver = DamageResolver.new(CriticalResolver.new(GodotRandomSourceAdapter.new(rng)))
	initialize_rooms()
	initialize_defenders()
	build_interface()
	reset_run()


func initialize_map_runtime_data() -> void:
	map_nodes.clear()
	map_edges = dungeon_map_definition.get_graph_edges()
	room_nodes.clear()
	room_name_keys.clear()
	facility_slot_positions.clear()
	facility_slot_name_keys.clear()
	var grid_size := dungeon_map_definition.get_grid_size()
	for grid_position in dungeon_map_definition.get_graph_nodes():
		map_nodes.append(Vector2(
			float(grid_position.x) / float(grid_size.x - 1),
			float(grid_position.y) / float(grid_size.y - 1)
		))
	for slot in dungeon_map_definition.get_room_slots():
		room_nodes.append(slot.get_node_index())
		room_name_keys.append(slot.get_display_name_key())
	for slot in dungeon_map_definition.get_facility_slots():
		facility_slot_positions.append(slot.get_grid_position())
		facility_slot_name_keys.append(slot.get_display_name_key())
	entrance_node = dungeon_map_definition.get_entrance_nodes()[0]
	hero_guard_node = dungeon_map_definition.get_hero_guard_node()
	nest_node = dungeon_map_definition.get_nest_node()


func initialize_rooms() -> void:
	rooms.clear()
	var slots := dungeon_map_definition.get_room_slots()
	for index in slots.size():
		var slot := slots[index]
		rooms.append({
			"name_key": room_name_keys[index],
			"node": room_nodes[index],
			"size": room_size_index_for_capacity(slot.get_default_capacity()),
			"enabled": true,
			"fixed": slot.is_fixed(),
			"trap": 0,
			"trap_active": 0.0,
			"trap_cooldown": 0.0,
			"trap_tick": 0.0,
		})


func room_size_index_for_capacity(capacity: int) -> int:
	for index in ROOM_SIZES.size():
		if int(ROOM_SIZES[index]["capacity"]) == capacity:
			return index
	return 0


func initialize_defenders() -> void:
	defenders = [
		make_defender(&"rock_jaw", 0),
		make_defender(&"red_claw", 0),
		make_defender(&"sprout_priest", 1),
		make_defender(&"ash_eye", 1),
		make_defender(&"rune_flame", 2),
		make_defender(&"long_ear", 3),
	]


func make_defender(character_id: StringName, room_index: int) -> CharacterCombatState:
	var definition := character_catalog.get_definition(character_id)
	return CharacterCombatState.new(
		definition,
		room_index,
		rng.randf_range(0.0, definition.get_attack_cooldown())
	)


func text(key: StringName) -> String:
	return tr(key).replace("\\n", "\n")


func build_interface() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var title := Label.new()
	title.text = text(&"UI_TITLE")
	title.position = Vector2(32, 18)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", GOLD)
	add_child(title)

	status_label = Label.new()
	status_label.position = Vector2(32, 51)
	status_label.size = Vector2(1050, 32)
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", INK)
	add_child(status_label)

	hero_label = Label.new()
	hero_label.position = Vector2(1080, 18)
	hero_label.size = Vector2(480, 60)
	hero_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hero_label.add_theme_font_size_override("font_size", 17)
	hero_label.add_theme_color_override("font_color", ACCENT)
	add_child(hero_label)

	battlefield = BattlefieldView.new()
	battlefield.controller = self
	battlefield.position = Vector2(30, 96)
	battlefield.size = Vector2(1540, 545)
	battlefield.mouse_filter = Control.MOUSE_FILTER_STOP
	battlefield.clip_contents = true
	add_child(battlefield)

	intel_label = Label.new()
	intel_label.position = Vector2(36, 105)
	intel_label.size = Vector2(1480, 55)
	intel_label.add_theme_font_size_override("font_size", 15)
	intel_label.add_theme_color_override("font_color", MUTED)
	intel_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(intel_label)

	var controls_panel := PanelContainer.new()
	controls_panel.position = Vector2(30, 660)
	controls_panel.size = Vector2(1540, 205)
	controls_panel.add_theme_stylebox_override("panel", panel_style(PANEL, Color("#303a50"), 10))
	add_child(controls_panel)

	var controls := VBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	controls_panel.add_child(controls)

	var room_row := HBoxContainer.new()
	room_row.alignment = BoxContainer.ALIGNMENT_CENTER
	room_row.add_theme_constant_override("separation", 14)
	controls.add_child(room_row)

	for index in rooms.size():
		var room_card := VBoxContainer.new()
		room_card.custom_minimum_size = Vector2(160, 78)
		var room_title := Label.new()
		room_title.text = text(&"UI_ROOM_SETUP") % text(room_name_keys[index])
		room_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		room_title.add_theme_color_override("font_color", MUTED)
		room_card.add_child(room_title)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		room_card.add_child(row)

		var size_button := make_button("", Color("#37455f"))
		size_button.custom_minimum_size = Vector2(70, 40)
		var captured_room := index
		size_button.pressed.connect(func(): cycle_room_size(captured_room))
		row.add_child(size_button)
		room_size_buttons.append(size_button)

		var trap_button := make_button("", Color("#59443a"))
		trap_button.custom_minimum_size = Vector2(84, 40)
		trap_button.pressed.connect(func(): cycle_trap(captured_room))
		row.add_child(trap_button)
		trap_buttons.append(trap_button)
		room_row.add_child(room_card)

	var action_column := VBoxContainer.new()
	action_column.custom_minimum_size = Vector2(440, 78)
	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("separation", 8)
	action_column.add_child(action_row)

	start_button = make_button(text(&"BUTTON_START_INVASION"), Color("#287b6d"))
	start_button.custom_minimum_size = Vector2(118, 46)
	start_button.pressed.connect(start_battle)
	action_row.add_child(start_button)

	active_button = make_button(text(&"SKILL_DRAGON_ROAR"), Color("#8f493e"))
	active_button.custom_minimum_size = Vector2(118, 46)
	active_button.pressed.connect(use_roar)
	action_row.add_child(active_button)

	skill_button = make_button(text(&"BUTTON_SKILL_CHOICE"), Color("#66519b"))
	skill_button.custom_minimum_size = Vector2(118, 46)
	skill_button.pressed.connect(open_skill_choice)
	action_row.add_child(skill_button)

	var reset_button := make_button(text(&"BUTTON_RESET"), Color("#3b4352"))
	reset_button.custom_minimum_size = Vector2(104, 46)
	reset_button.pressed.connect(reset_run)
	action_row.add_child(reset_button)

	var difficulty_row := HBoxContainer.new()
	difficulty_row.alignment = BoxContainer.ALIGNMENT_CENTER
	difficulty_row.add_theme_constant_override("separation", 8)
	action_column.add_child(difficulty_row)

	difficulty_label = Label.new()
	difficulty_label.custom_minimum_size = Vector2(132, 24)
	difficulty_label.add_theme_font_size_override("font_size", 15)
	difficulty_label.add_theme_color_override("font_color", GOLD)
	difficulty_row.add_child(difficulty_label)

	difficulty_slider = HSlider.new()
	difficulty_slider.min_value = 1
	difficulty_slider.max_value = 100
	difficulty_slider.step = 1
	difficulty_slider.value = difficulty
	difficulty_slider.custom_minimum_size = Vector2(310, 24)
	difficulty_slider.value_changed.connect(set_difficulty)
	difficulty_row.add_child(difficulty_slider)
	room_row.add_child(action_column)

	hint_label = Label.new()
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_font_size_override("font_size", 16)
	hint_label.add_theme_color_override("font_color", INK)
	controls.add_child(hint_label)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 16)
	toast_label.add_theme_color_override("font_color", GOLD)
	controls.add_child(toast_label)

	overlay = PanelContainer.new()
	overlay.position = Vector2(360, 155)
	overlay.size = Vector2(880, 590)
	overlay.add_theme_stylebox_override("panel", panel_style(Color("#111722"), GOLD, 14, 3))
	overlay.visible = false
	overlay.z_index = 20
	add_child(overlay)

	overlay_content = VBoxContainer.new()
	overlay_content.add_theme_constant_override("separation", 12)
	overlay.add_child(overlay_content)


func panel_style(color: Color, border_color: Color, radius: int, border_width: int = 1) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = border_color
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 20
	style.content_margin_right = 20
	style.content_margin_top = 16
	style.content_margin_bottom = 16
	return style


func make_button(text_value: String, color: Color) -> Button:
	var button := Button.new()
	button.text = text_value
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", INK)
	button.add_theme_stylebox_override("normal", panel_style(color, color.lightened(0.18), 7))
	button.add_theme_stylebox_override("hover", panel_style(color.lightened(0.10), color.lightened(0.28), 7, 2))
	button.add_theme_stylebox_override("pressed", panel_style(color.darkened(0.12), color.lightened(0.10), 7))
	button.add_theme_stylebox_override("disabled", panel_style(Color("#262b34"), Color("#353b47"), 7))
	return button


func reset_run() -> void:
	stage_index = 1
	pause_during_skill_choice = true
	mana = 24
	nest_hp = nest_max_hp
	checkpoint_damage_bonus = 0.0
	checkpoint_trap_multiplier = 1.0
	total_kills = 0
	active_uses = 0
	moves_made = 0
	initialize_rooms()
	initialize_defenders()
	prepare_stage()
	show_toast(text(&"TOAST_PREPARE_DEFENSE"))


func prepare_stage() -> void:
	phase = Phase.PREPARATION
	tactical_pause = false
	overlay.visible = false
	enemies.clear()
	selected_defender = -1
	wave_index = -1
	spawn_queue.clear()
	stage_kills = 0
	reset_combat_growth()
	for room in rooms:
		room["trap_active"] = 0.0
		room["trap_cooldown"] = 0.0
		room["trap_tick"] = 0.0
	for unit in defenders:
		unit.reset_for_stage(rng.randf_range(0.0, unit.get_definition().get_attack_cooldown()))
	command_max = 12
	command_points = command_max
	update_intel()
	refresh_buttons()


func reset_combat_growth() -> void:
	hero_level = 1
	hero_xp = 0
	hero_next_xp = 12
	pending_normal_choices = 0
	pending_special_choices = 0
	hero_skill_levels.clear()
	global_damage_bonus = checkpoint_damage_bonus
	trap_cooldown_multiplier = checkpoint_trap_multiplier
	healing_bonus = 0.0
	kill_mana_bonus = 0.0
	roar_cooldown = 0.0


func cycle_room_size(room_index: int) -> void:
	if phase != Phase.PREPARATION:
		show_toast(text(&"TOAST_ROOM_BEFORE_BATTLE_ONLY"))
		return
	if bool(rooms[room_index]["fixed"]):
		return
	var occupant_count := defenders_in_room(room_index).size()
	if not bool(rooms[room_index]["enabled"]):
		rooms[room_index]["enabled"] = true
		rooms[room_index]["size"] = 0
		show_toast(text(&"TOAST_SMALL_ROOM_CREATED") % text(rooms[room_index]["name_key"]))
	elif int(rooms[room_index]["size"]) < ROOM_SIZES.size() - 1:
		rooms[room_index]["size"] = int(rooms[room_index]["size"]) + 1
		show_toast(text(&"TOAST_ROOM_SIZE_CHANGED") % [text(rooms[room_index]["name_key"]), text(ROOM_SIZES[int(rooms[room_index]["size"])]["name_key"])])
	elif occupant_count == 0:
		rooms[room_index]["enabled"] = false
		rooms[room_index]["trap"] = 0
		show_toast(text(&"TOAST_ROOM_CHANGED_TO_CORRIDOR") % text(rooms[room_index]["name_key"]))
	else:
		var smallest_fitting := 0
		while smallest_fitting < ROOM_SIZES.size() - 1 and int(ROOM_SIZES[smallest_fitting]["capacity"]) < occupant_count:
			smallest_fitting += 1
		rooms[room_index]["size"] = smallest_fitting
		show_toast(text(&"TOAST_ROOM_OCCUPIED_RESIZED") % text(ROOM_SIZES[smallest_fitting]["name_key"]))
	refresh_buttons()
	battlefield.queue_redraw()


func cycle_trap(room_index: int) -> void:
	if phase != Phase.PREPARATION:
		show_toast(text(&"TOAST_TRAP_BEFORE_BATTLE_ONLY"))
		return
	if not bool(rooms[room_index]["enabled"]):
		show_toast(text(&"TOAST_CREATE_ROOM_FIRST"))
		return
	rooms[room_index]["trap"] = (int(rooms[room_index]["trap"]) + 1) % TRAPS.size()
	var trap: Dictionary = TRAPS[int(rooms[room_index]["trap"])]
	show_toast(text(&"TOAST_TRAP_INSTALLED") % [room_index + 1, text(trap["name_key"])])
	refresh_buttons()
	battlefield.queue_redraw()


func start_battle() -> void:
	if phase != Phase.PREPARATION:
		return
	phase = Phase.BATTLE
	tactical_pause = false
	selected_defender = -1
	wave_index = -1
	spawn_queue.clear()
	stage_elapsed = 0.0
	wave_delay = 0.8
	spawn_timer = 0.0
	show_toast(text(&"TOAST_INVASION_STARTED"))
	refresh_buttons()


func set_difficulty(value: float) -> void:
	if phase != Phase.PREPARATION:
		if difficulty_slider:
			difficulty_slider.set_value_no_signal(difficulty)
		return
	difficulty = clampi(int(round(value)), 1, 100)
	update_intel()
	refresh_buttons()
	show_toast(text(&"TOAST_DIFFICULTY_CHANGED") % [difficulty, difficulty_tier_name()])


func _process(delta: float) -> void:
	if phase == Phase.BATTLE and not tactical_pause:
		update_battle(delta)
	update_interface()
	if battlefield:
		battlefield.queue_redraw()


func update_battle(delta: float) -> void:
	stage_elapsed += delta
	roar_cooldown = maxf(0.0, roar_cooldown - delta)
	for unit in defenders:
		unit.reposition_cooldown = maxf(0.0, unit.reposition_cooldown - delta)
		unit.flash_duration = maxf(0.0, unit.flash_duration - delta)

	update_wave_spawning(delta)
	update_traps(delta)
	update_blocking_and_enemies(delta)
	update_defenders(delta)
	cleanup_defeated_enemies()

	if nest_hp <= 0:
		show_defeat()
		return

	if wave_index >= get_wave_plan().size() - 1 and spawn_queue.is_empty() and enemies.is_empty():
		complete_stage()


func update_wave_spawning(delta: float) -> void:
	if not spawn_queue.is_empty():
		spawn_timer -= delta
		if spawn_timer <= 0.0:
			spawn_enemy(spawn_queue.pop_front())
			spawn_timer = spawn_interval
		return

	if wave_index < get_wave_plan().size() - 1:
		var next_wave_time := 1.0 + float(wave_index + 1) * current_wave_interval()
		if stage_elapsed >= next_wave_time:
			start_next_wave()


func start_next_wave() -> void:
	wave_index += 1
	spawn_route_cursor = 0
	var plan := get_wave_plan()
	for enemy_type in plan[wave_index]:
		spawn_queue.append(enemy_type)
	spawn_interval = current_spawn_window() / maxf(1.0, float(spawn_queue.size()))
	spawn_timer = 0.05
	command_points = mini(command_max, command_points + 3)
	wave_delay = 1.4
	show_toast(text(&"TOAST_WAVE_STARTED") % [wave_index + 1, plan.size(), wave_route_name()])


func wave_route_patterns() -> Array:
	var patterns: Array = get_stage_config()["routes"]
	return patterns[clampi(wave_index, 0, patterns.size() - 1)]


func wave_route_name() -> String:
	var pattern := wave_route_patterns()
	if pattern.size() > 1:
		return text(&"ROUTE_BOTH")
	var route: Array = pattern[0]
	for route_definition in dungeon_map_definition.get_routes():
		if route == Array(route_definition.get_node_indices()):
			return text(route_definition.get_display_name_key())
	return text(&"ROUTE_BOTH")


func get_wave_plan() -> Array:
	var scaled_plan: Array = []
	for base_wave in get_stage_config()["waves"]:
		scaled_plan.append(scale_wave_for_difficulty(base_wave))
	return scaled_plan


func scale_wave_for_difficulty(base_wave: Array) -> Array[String]:
	var counts: Dictionary = {}
	var order: Array[String] = []
	for enemy_type in base_wave:
		var type_name := String(enemy_type)
		if not counts.has(type_name):
			counts[type_name] = 0
			order.append(type_name)
		counts[type_name] = int(counts[type_name]) + 1

	var result: Array[String] = []
	var count_scale := current_difficulty_multipliers().get_enemy_count()
	for enemy_type in order:
		var adjusted_count := maxi(1, int(round(float(counts[enemy_type]) * count_scale)))
		for ignored in adjusted_count:
			result.append(enemy_type)
	return result


func difficulty_modifier(easy_value: float, hard_value: float, exponent: float = 1.0) -> float:
	if difficulty <= REFERENCE_DIFFICULTY:
		var easy_progress := float(difficulty - 1) / float(REFERENCE_DIFFICULTY - 1)
		return lerpf(easy_value, 1.0, pow(easy_progress, exponent))
	var hard_progress := float(difficulty - REFERENCE_DIFFICULTY) / float(100 - REFERENCE_DIFFICULTY)
	return lerpf(1.0, hard_value, pow(hard_progress, exponent))


func current_difficulty_multipliers() -> DifficultyMultipliers:
	return difficulty_scaler.get_multipliers(DifficultyLevel.new(difficulty))


func difficulty_tier_name() -> String:
	if difficulty <= 20:
		return text(&"DIFFICULTY_BEGINNER")
	if difficulty <= 40:
		return text(&"DIFFICULTY_NORMAL")
	if difficulty <= 60:
		return text(&"DIFFICULTY_CHALLENGE")
	if difficulty <= 80:
		return text(&"DIFFICULTY_EXPERT")
	if difficulty < 100:
		return text(&"DIFFICULTY_EXTREME")
	return text(&"DIFFICULTY_COMPLETE")


func get_stage_config() -> Dictionary:
	var upper := get_map_route_nodes(&"upper")
	var central := get_map_route_nodes(&"central")
	var lower := get_map_route_nodes(&"lower")
	if stage_index == 1:
		return {
			"name_key": &"STAGE_SPLIT_APPROACH_NAME",
			"focus_key": &"STAGE_SPLIT_APPROACH_FOCUS",
			"wave_interval": 60.0,
			"spawn_window": 22.0,
			"enemy_hp_scale": 1.90,
			"enemy_damage_scale": 1.45,
			"enemy_speed_scale": 1.12,
			"routes": [[upper], [lower], [upper, lower], [central], [upper, central, lower]],
			"waves": [
				build_wave([["scout", 16]]),
				build_wave([["scout", 12], ["soldier", 8]]),
				build_wave([["scout", 12], ["soldier", 12], ["brute", 4]]),
				build_wave([["soldier", 14], ["brute", 8]]),
				build_wave([["captain", 3], ["soldier", 12], ["brute", 8]]),
			],
		}
	return {
		"name_key": &"STAGE_ARMORED_COLUMN_NAME",
		"focus_key": &"STAGE_ARMORED_COLUMN_FOCUS",
		"wave_interval": 42.0,
		"spawn_window": 22.0,
		"enemy_hp_scale": 2.10,
		"enemy_damage_scale": 1.55,
		"enemy_speed_scale": 1.10,
		"routes": [[lower], [upper], [central], [upper, lower], [central, lower], [upper, central], [upper, central, lower]],
		"waves": [
			build_wave([["scout", 12], ["soldier", 10]]),
			build_wave([["soldier", 14], ["brute", 6]]),
			build_wave([["scout", 10], ["soldier", 12], ["brute", 8]]),
			build_wave([["soldier", 14], ["brute", 10]]),
			build_wave([["captain", 2], ["soldier", 12], ["brute", 9]]),
			build_wave([["captain", 3], ["soldier", 12], ["brute", 10]]),
			build_wave([["captain", 4], ["soldier", 14], ["brute", 12]]),
		],
	}


func get_map_route_nodes(route_id: StringName) -> Array:
	var route := dungeon_map_definition.get_route(route_id)
	assert(route != null, "map route is missing: %s" % route_id)
	return Array(route.get_node_indices())


func current_wave_interval() -> float:
	return float(get_stage_config()["wave_interval"])


func current_spawn_window() -> float:
	return float(get_stage_config()["spawn_window"]) * current_difficulty_multipliers().get_spawn_window()


func build_wave(parts: Array) -> Array[String]:
	var result: Array[String] = []
	for part in parts:
		for ignored in int(part[1]):
			result.append(String(part[0]))
	return result


func spawn_enemy(enemy_type: String) -> void:
	var data := enemy_data(enemy_type)
	var config := get_stage_config()
	var difficulty_multipliers := current_difficulty_multipliers()
	var hp_scale := float(config["enemy_hp_scale"]) * difficulty_multipliers.get_enemy_health()
	var damage_scale := float(config["enemy_damage_scale"]) * difficulty_multipliers.get_enemy_attack()
	var speed_scale := float(config["enemy_speed_scale"]) * difficulty_multipliers.get_enemy_speed()
	var patterns := wave_route_patterns()
	var route: Array = patterns[spawn_route_cursor % patterns.size()].duplicate()
	spawn_route_cursor += 1
	enemy_serial += 1
	enemies.append({
		"id": enemy_serial,
		"type": enemy_type,
		"name_key": data["name_key"],
		"max_hp": float(data["hp"]) * hp_scale,
		"hp": float(data["hp"]) * hp_scale,
		"speed": float(data["speed"]) * speed_scale,
		"damage": float(data["damage"]) * damage_scale,
		"reward": int(data["reward"]),
		"xp_reward": int(data["xp"]),
		"nest_damage": int(data["nest_damage"]),
		"color": data["color"],
		"route": route,
		"segment": 0,
		"segment_progress": 0.0,
		"at_node": false,
		"room": -1,
		"blocked": false,
		"blocker": -1,
		"attack_timer": rng.randf_range(0.3, 0.9),
		"slow_timer": 0.0,
		"last_hit": -1,
		"escaped": false,
	})


func enemy_data(enemy_type: String) -> Dictionary:
	match enemy_type:
		"scout":
			return {"name_key": &"ENEMY_SCOUT", "hp": 42.0, "speed": 0.085, "damage": 4.0, "reward": 0, "xp": 4, "nest_damage": 1, "color": Color("#e9c86c")}
		"soldier":
			return {"name_key": &"ENEMY_SWORDSMAN", "hp": 92.0, "speed": 0.055, "damage": 7.0, "reward": 1, "xp": 7, "nest_damage": 1, "color": Color("#e98168")}
		"brute":
			return {"name_key": &"ENEMY_HEAVY", "hp": 195.0, "speed": 0.032, "damage": 11.0, "reward": 2, "xp": 13, "nest_damage": 2, "color": Color("#a88d7b")}
		_:
			return {"name_key": &"ENEMY_CAPTAIN", "hp": 390.0, "speed": 0.025, "damage": 15.0, "reward": 5, "xp": 28, "nest_damage": 3, "color": Color("#e34f65")}


func update_blocking_and_enemies(delta: float) -> void:
	var room_enemies: Array[Array] = []
	for ignored in rooms.size():
		room_enemies.append([])
	for enemy in enemies:
		enemy["blocked"] = false
		enemy["blocker"] = -1
		if bool(enemy["at_node"]) and int(enemy["room"]) >= 0:
			room_enemies[int(enemy["room"])].append(enemy)

	for room_index in rooms.size():
		var blockers: Array[int] = []
		for unit_index in defenders_in_room(room_index):
			var unit := defenders[unit_index]
			var block_count := effective_block(unit)
			for ignored in block_count:
				blockers.append(unit_index)
		for enemy_index in room_enemies[room_index].size():
			if enemy_index < blockers.size():
				room_enemies[room_index][enemy_index]["blocked"] = true
				room_enemies[room_index][enemy_index]["blocker"] = blockers[enemy_index]

	for enemy in enemies:
		enemy["slow_timer"] = maxf(0.0, float(enemy["slow_timer"]) - delta)
		if bool(enemy["blocked"]):
			enemy["attack_timer"] = float(enemy["attack_timer"]) - delta
			if float(enemy["attack_timer"]) <= 0.0:
				var blocker_index := int(enemy["blocker"])
				if blocker_index >= 0 and defenders[blocker_index].is_alive():
					var blocker := defenders[blocker_index]
					if blocker.receive_damage(float(enemy["damage"])):
						show_toast(text(&"TOAST_DEFENDER_DEFEATED") % text(blocker.get_definition().get_display_name_key()))
				enemy["attack_timer"] = 1.25
		else:
			if bool(enemy["at_node"]):
				enemy["at_node"] = false
				enemy["room"] = -1
				continue
			var route: Array = enemy["route"]
			var segment := int(enemy["segment"])
			if segment >= route.size() - 1:
				continue
			var from_node := int(route[segment])
			var to_node := int(route[segment + 1])
			var segment_length := maxf(0.01, map_nodes[from_node].distance_to(map_nodes[to_node]))
			var speed_scale := 0.42 if float(enemy["slow_timer"]) > 0.0 else 1.0
			enemy["segment_progress"] = float(enemy["segment_progress"]) + float(enemy["speed"]) * speed_scale * delta / segment_length
			if float(enemy["segment_progress"]) >= 1.0:
				enemy["segment"] = segment + 1
				enemy["segment_progress"] = 0.0
				var arrived_node := int(route[segment + 1])
				if int(enemy["segment"]) >= route.size() - 1:
					enemy["escaped"] = true
				else:
					var room_index := room_index_for_node(arrived_node)
					if room_index >= 0 and bool(rooms[room_index]["enabled"]):
						enemy["at_node"] = true
						enemy["room"] = room_index

	for index in range(enemies.size() - 1, -1, -1):
		if bool(enemies[index]["escaped"]):
			nest_hp -= int(enemies[index]["nest_damage"])
			show_toast(text(&"TOAST_ENEMY_REACHED_NEST") % text(enemies[index]["name_key"]))
			enemies.remove_at(index)


func room_index_for_node(node_index: int) -> int:
	for room_index in rooms.size():
		if int(rooms[room_index]["node"]) == node_index:
			return room_index
	return -1


func enemy_nearest_node(enemy: Dictionary) -> int:
	var route: Array = enemy["route"]
	var segment := int(enemy["segment"])
	if bool(enemy["at_node"]) or segment >= route.size() - 1:
		return int(route[segment])
	return int(route[segment + 1]) if float(enemy["segment_progress"]) >= 0.5 else int(route[segment])


func effective_block(unit: CharacterCombatState) -> int:
	if not unit.is_alive():
		return 0
	var amount := unit.get_definition().get_block_capacity()
	if unit.get_definition().get_role() == CharacterRole.Type.TANK and unit.level >= 3:
		amount += 1
	return amount


func update_defenders(delta: float) -> void:
	for unit_index in defenders.size():
		var unit := defenders[unit_index]
		if not unit.is_alive():
			continue
		unit.attack_timer -= delta
		if unit.attack_timer > 0.0:
			continue

		if unit.get_definition().get_role() == CharacterRole.Type.HEALER:
			perform_heal(unit_index)
		else:
			perform_attack(unit_index)
		var haste := 0.88 if unit.level >= 5 else 1.0
		unit.attack_timer = unit.get_definition().get_attack_cooldown() * haste


func perform_heal(unit_index: int) -> void:
	var healer := defenders[unit_index]
	var candidates: Array[int] = []
	for ally_index in defenders_in_room(healer.room_index):
		if defenders[ally_index].current_health < defenders[ally_index].get_definition().get_maximum_health():
			candidates.append(ally_index)
	if candidates.is_empty():
		return
	candidates.sort_custom(func(a, b): return defenders[a].current_health / defenders[a].get_definition().get_maximum_health() < defenders[b].current_health / defenders[b].get_definition().get_maximum_health())
	var target := defenders[candidates[0]]
	var heal_amount := 14.0 * (1.0 + float(healer.level - 1) * 0.07 + healing_bonus)
	if healer.level >= 3:
		for ally_index in defenders_in_room(healer.room_index):
			defenders[ally_index].heal(heal_amount * 0.35)
	target.heal(heal_amount)


func perform_attack(unit_index: int) -> void:
	var unit := defenders[unit_index]
	var target_candidates: Array[Dictionary] = []
	var definition := unit.get_definition()
	var attack_range := definition.get_attack_range()
	if definition.get_role() == CharacterRole.Type.ARCHER and unit.level >= 3:
		attack_range += 0.10
	var unit_node := int(rooms[unit.room_index]["node"])
	for enemy in enemies:
		if enemy_is_visible(unit_node, enemy, attack_range):
			target_candidates.append(enemy)
	if target_candidates.is_empty():
		return
	target_candidates.sort_custom(func(a, b): return enemy_route_progress(a) > enemy_route_progress(b))

	var base_damage := definition.get_base_damage() * (1.0 + float(unit.level - 1) * 0.065 + global_damage_bonus + float(hero_level - 1) * 0.015)
	var damage_result := damage_resolver.resolve(DamageRequest.new(base_damage), unit.get_critical_state())
	var damage := damage_result.get_final_damage()
	var hit_count := 1
	if definition.get_role() == CharacterRole.Type.MAGE and unit.level >= 3:
		hit_count = 3
	if definition.get_role() == CharacterRole.Type.ARCHER and unit.level >= 8:
		hit_count = 2
	for index in mini(hit_count, target_candidates.size()):
		target_candidates[index]["hp"] = float(target_candidates[index]["hp"]) - damage
		target_candidates[index]["last_hit"] = unit_index


func enemy_normalized_position(enemy: Dictionary) -> Vector2:
	var route: Array = enemy["route"]
	var segment := int(enemy["segment"])
	if bool(enemy["at_node"]) or segment >= route.size() - 1:
		return map_nodes[int(route[segment])]
	return map_nodes[int(route[segment])].lerp(map_nodes[int(route[segment + 1])], clampf(float(enemy["segment_progress"]), 0.0, 1.0))


func nodes_are_connected(first_node: int, second_node: int) -> bool:
	for edge in map_edges:
		if (edge.x == first_node and edge.y == second_node) or (edge.y == first_node and edge.x == second_node):
			return true
	return false


func enemy_is_visible(unit_node: int, enemy: Dictionary, attack_range: float) -> bool:
	var route: Array = enemy["route"]
	var segment := int(enemy["segment"])
	var enemy_position := enemy_normalized_position(enemy)
	if map_nodes[unit_node].distance_to(enemy_position) > attack_range:
		return false

	if bool(enemy["at_node"]) or segment >= route.size() - 1:
		var target_node := int(route[segment])
		return target_node == unit_node or nodes_are_connected(unit_node, target_node)

	var from_node := int(route[segment])
	var to_node := int(route[segment + 1])
	return unit_node == from_node or unit_node == to_node


func graph_distance(from_node: int, to_node: int) -> int:
	if from_node == to_node:
		return 0
	var visited := {from_node: true}
	var frontier: Array[int] = [from_node]
	var distance := 0
	while not frontier.is_empty():
		distance += 1
		var next_frontier: Array[int] = []
		for node in frontier:
			for edge in map_edges:
				var neighbor := -1
				if edge.x == node:
					neighbor = edge.y
				elif edge.y == node:
					neighbor = edge.x
				if neighbor >= 0 and not visited.has(neighbor):
					if neighbor == to_node:
						return distance
					visited[neighbor] = true
					next_frontier.append(neighbor)
		frontier = next_frontier
	return 99


func enemy_route_progress(enemy: Dictionary) -> float:
	return float(enemy["segment"]) + float(enemy["segment_progress"])


func update_traps(delta: float) -> void:
	for room_index in rooms.size():
		var room := rooms[room_index]
		var trap_index := int(room["trap"])
		if trap_index == 0:
			continue
		var trap: Dictionary = TRAPS[trap_index]
		if float(room["trap_active"]) > 0.0:
			room["trap_active"] = maxf(0.0, float(room["trap_active"]) - delta)
			room["trap_tick"] = float(room["trap_tick"]) - delta
			if float(room["trap_tick"]) <= 0.0:
				apply_trap_effect(room_index, trap_index)
				room["trap_tick"] = 0.45
			if float(room["trap_active"]) <= 0.0:
				room["trap_cooldown"] = float(trap["cooldown"]) * trap_cooldown_multiplier
		elif float(room["trap_cooldown"]) > 0.0:
			room["trap_cooldown"] = maxf(0.0, float(room["trap_cooldown"]) - delta)
		elif has_enemy_in_room(room_index):
			room["trap_active"] = float(trap["duration"])
			room["trap_tick"] = 0.0
			show_toast(text(&"TOAST_TRAP_TRIGGERED") % [room_index + 1, text(trap["name_key"])])


func apply_trap_effect(room_index: int, trap_index: int) -> void:
	var trap: Dictionary = TRAPS[trap_index]
	var targets: Array[Dictionary] = []
	for enemy in enemies:
		if int(enemy["room"]) == room_index:
			targets.append(enemy)
	targets.sort_custom(func(a, b): return enemy_route_progress(a) > enemy_route_progress(b))
	for index in mini(int(trap["capacity"]), targets.size()):
		match trap_index:
			1:
				targets[index]["hp"] = float(targets[index]["hp"]) - 24.0
				targets[index]["last_hit"] = -1
			2:
				targets[index]["slow_timer"] = maxf(float(targets[index]["slow_timer"]), 1.2)
			3:
				targets[index]["hp"] = float(targets[index]["hp"]) - 10.0
				targets[index]["last_hit"] = -1


func cleanup_defeated_enemies() -> void:
	for index in range(enemies.size() - 1, -1, -1):
		if float(enemies[index]["hp"]) <= 0.0:
			award_enemy_defeat(enemies[index], int(enemies[index]["last_hit"]))
			enemies.remove_at(index)


func award_enemy_defeat(enemy: Dictionary, killer_index: int) -> void:
	var reward_float := float(enemy["reward"]) + kill_mana_bonus
	var reward := int(floor(reward_float))
	if rng.randf() < reward_float - float(reward):
		reward += 1
	mana += reward
	total_kills += 1
	stage_kills += 1
	add_hero_xp(int(enemy["xp_reward"]))

	for unit_index in defenders.size():
		var unit := defenders[unit_index]
		if not unit.is_alive():
			continue
		var gained := 1
		if unit.room_index == int(enemy["room"]):
			gained += 2
		if unit_index == killer_index:
			gained += 1
		if unit.level < highest_defender_level() - 1:
			gained += 1
		add_defender_xp(unit_index, gained)


func add_hero_xp(amount: int) -> void:
	hero_xp += amount
	while hero_xp >= hero_next_xp and hero_level < 25:
		hero_xp -= hero_next_xp
		hero_level += 1
		hero_next_xp = 10 + hero_level * 2
		if hero_level % 2 == 0:
			pending_normal_choices += 1
		if hero_level % 5 == 0:
			pending_special_choices += 1
		show_toast(text(&"TOAST_HERO_LEVEL_UP") % hero_level)


func add_defender_xp(unit_index: int, amount: int) -> void:
	var unit := defenders[unit_index]
	for gained_level in unit.add_experience(amount):
		if gained_level == 5 and unit.get_definition().get_role() == CharacterRole.Type.MELEE:
			unit.set_critical_profile(CriticalProfile.new(0.28, 1.8))
		if gained_level in [3, 5, 8, 11, 15, 20]:
			show_toast(text(&"TOAST_DEFENDER_LEVEL_UP") % [text(unit.get_definition().get_display_name_key()), gained_level, defender_unlock_text(unit)])


func defender_unlock_text(unit: CharacterCombatState) -> String:
	var level := unit.level
	if level == 3:
		match unit.get_definition().get_role():
			CharacterRole.Type.TANK: return text(&"UNLOCK_BLOCK_PLUS_ONE")
			CharacterRole.Type.HEALER: return text(&"UNLOCK_ROOM_HEAL")
			CharacterRole.Type.ARCHER: return text(&"UNLOCK_CORRIDOR_RANGE")
			CharacterRole.Type.MAGE: return text(&"UNLOCK_THREE_TARGETS")
			_: return text(&"UNLOCK_ATTACK_UP")
	if level == 5:
		return text(&"UNLOCK_SPEED_UP")
	if level == 8:
		return text(&"UNLOCK_ROLE_UP")
	if level == 11:
		return text(&"UNLOCK_SKILL_EVOLUTION")
	if level == 15:
		return text(&"UNLOCK_UNIQUE_PASSIVE")
	return text(&"UNLOCK_FINAL_AWAKENING")


func highest_defender_level() -> int:
	var result := 1
	for unit in defenders:
		if unit.is_alive():
			result = maxi(result, unit.level)
	return result


func use_roar() -> void:
	if phase != Phase.BATTLE or tactical_pause:
		return
	var cost := maxi(4, 10 - int(hero_skill_levels.get("roar_cost", 0)) * 2)
	if roar_cooldown > 0.0:
		show_toast(text(&"TOAST_ROAR_COOLDOWN") % roar_cooldown)
		return
	if mana < cost:
		show_toast(text(&"TOAST_NOT_ENOUGH_MANA") % cost)
		return
	mana -= cost
	active_uses += 1
	var cooldown_scale := 1.0 - float(hero_skill_levels.get("roar_cooldown", 0)) * 0.12
	roar_cooldown = 12.0 * maxf(0.45, cooldown_scale)
	var damage := 30.0 * (1.0 + float(hero_skill_levels.get("roar_power", 0)) * 0.35)
	for enemy in enemies:
		enemy["hp"] = float(enemy["hp"]) - damage
		if bool(enemy["at_node"]) and int(enemy["segment"]) > 0:
			enemy["at_node"] = false
			enemy["room"] = -1
			enemy["segment"] = int(enemy["segment"]) - 1
			enemy["segment_progress"] = 0.82
		else:
			enemy["segment_progress"] = maxf(0.0, float(enemy["segment_progress"]) - 0.22)
		enemy["last_hit"] = -2
	show_toast(text(&"TOAST_ROAR_USED"))


func open_skill_choice() -> void:
	if phase != Phase.BATTLE or tactical_pause:
		return
	if pending_normal_choices + pending_special_choices <= 0:
		show_toast(text(&"TOAST_NO_SKILL_CHOICE"))
		return
	var special := pending_special_choices > 0
	tactical_pause = pause_during_skill_choice
	overlay.visible = true
	clear_overlay()

	var title := Label.new()
	title.text = text(&"UI_SPECIAL_CHOICE_TITLE") if special else text(&"UI_SKILL_CHOICE_TITLE")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", GOLD if special else ACCENT)
	overlay_content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = text(&"UI_SKILL_CHOICE_SUBTITLE") % [pending_normal_choices, pending_special_choices]
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", MUTED)
	overlay_content.add_child(subtitle)

	var pause_toggle := CheckButton.new()
	pause_toggle.text = text(&"UI_PAUSE_DURING_SKILL_CHOICE")
	pause_toggle.button_pressed = pause_during_skill_choice
	pause_toggle.custom_minimum_size = Vector2(420, 42)
	pause_toggle.add_theme_font_size_override("font_size", 17)
	pause_toggle.add_theme_color_override("font_color", INK)
	pause_toggle.toggled.connect(set_skill_choice_pause)
	overlay_content.add_child(pause_toggle)

	var choices := get_skill_choices(5 if special else 3, special)
	for skill in choices:
		var current_level := int(hero_skill_levels.get(skill["id"], 0))
		var choice_button := make_button(text(&"UI_SKILL_OPTION") % [text(skill["name_key"]), current_level, current_level + 1, text(skill["description_key"])], Color("#3d355a") if special else Color("#294f55"))
		choice_button.custom_minimum_size = Vector2(760, 66)
		var captured_skill: Dictionary = skill
		choice_button.pressed.connect(func(): select_skill(captured_skill, special))
		overlay_content.add_child(choice_button)

	var close_button := make_button(text(&"BUTTON_CHOOSE_LATER"), Color("#343b48"))
	close_button.custom_minimum_size = Vector2(220, 42)
	close_button.pressed.connect(close_skill_overlay)
	overlay_content.add_child(close_button)


func get_skill_choices(count: int, special: bool) -> Array[Dictionary]:
	var pool: Array[Dictionary] = [
		{"id": "roar_power", "name_key": &"SKILL_ROAR_POWER_NAME", "description_key": &"SKILL_ROAR_POWER_DESC", "max": 4},
		{"id": "roar_cooldown", "name_key": &"SKILL_ROAR_COOLDOWN_NAME", "description_key": &"SKILL_ROAR_COOLDOWN_DESC", "max": 4},
		{"id": "roar_cost", "name_key": &"SKILL_ROAR_COST_NAME", "description_key": &"SKILL_ROAR_COST_DESC", "max": 3},
		{"id": "army_damage", "name_key": &"SKILL_ARMY_DAMAGE_NAME", "description_key": &"SKILL_ARMY_DAMAGE_DESC", "max": 5},
		{"id": "trap_mastery", "name_key": &"SKILL_TRAP_MASTERY_NAME", "description_key": &"SKILL_TRAP_MASTERY_DESC", "max": 4},
		{"id": "healing", "name_key": &"SKILL_HEALING_NAME", "description_key": &"SKILL_HEALING_DESC", "max": 4},
		{"id": "command", "name_key": &"SKILL_COMMAND_NAME", "description_key": &"SKILL_COMMAND_DESC", "max": 4},
		{"id": "mana_hunt", "name_key": &"SKILL_MANA_HUNT_NAME", "description_key": &"SKILL_MANA_HUNT_DESC", "max": 3},
	]
	if special:
		pool.append_array([
			{"id": "army_damage", "name_key": &"SKILL_ARMY_AWAKENING_NAME", "description_key": &"SKILL_ARMY_AWAKENING_DESC", "max": 5},
			{"id": "roar_power", "name_key": &"SKILL_ANCIENT_ROAR_NAME", "description_key": &"SKILL_ANCIENT_ROAR_DESC", "max": 4},
		])
	var available: Array[Dictionary] = []
	for skill in pool:
		if int(hero_skill_levels.get(skill["id"], 0)) < int(skill["max"]):
			var duplicate := false
			for existing in available:
				if existing["id"] == skill["id"]:
					duplicate = true
			if not duplicate:
				available.append(skill)
	available.shuffle()
	return available.slice(0, mini(count, available.size()))


func select_skill(skill: Dictionary, special: bool) -> void:
	var skill_id: String = skill["id"]
	hero_skill_levels[skill_id] = int(hero_skill_levels.get(skill_id, 0)) + 1
	match skill_id:
		"army_damage": global_damage_bonus += 0.12
		"trap_mastery": trap_cooldown_multiplier = maxf(0.55, trap_cooldown_multiplier * 0.90)
		"healing": healing_bonus += 0.22
		"command":
			command_max += 2
			command_points += 2
		"mana_hunt": kill_mana_bonus += 0.35
	if special:
		pending_special_choices -= 1
	else:
		pending_normal_choices -= 1
	show_toast(text(&"TOAST_SKILL_ACQUIRED") % text(skill["name_key"]))
	close_skill_overlay()


func close_skill_overlay() -> void:
	overlay.visible = false
	tactical_pause = false


func set_skill_choice_pause(enabled: bool) -> void:
	pause_during_skill_choice = enabled
	tactical_pause = enabled
	show_toast(text(&"TOAST_SKILL_PAUSED") if enabled else text(&"TOAST_SKILL_UNPAUSED"))


func complete_stage() -> void:
	if phase != Phase.BATTLE:
		return
	mana += 15
	if stage_index < max_stage:
		phase = Phase.CHECKPOINT
		show_checkpoint()
	else:
		phase = Phase.VICTORY
		show_final_result(true)


func show_checkpoint() -> void:
	tactical_pause = true
	overlay.visible = true
	clear_overlay()
	var title := Label.new()
	title.text = text(&"UI_STAGE_CLEARED_TITLE") % stage_index
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", GOLD)
	overlay_content.add_child(title)

	var result := Label.new()
	result.text = text(&"UI_STAGE_CLEARED_SUMMARY") % [stage_kills, nest_hp, nest_max_hp, mana]
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_font_size_override("font_size", 17)
	result.add_theme_color_override("font_color", INK)
	overlay_content.add_child(result)

	var options := [
		{"name_key": &"CHECKPOINT_HIRE_NAME", "description_key": &"CHECKPOINT_HIRE_DESC", "cost": 40, "id": "hire"},
		{"name_key": &"CHECKPOINT_DAMAGE_NAME", "description_key": &"CHECKPOINT_DAMAGE_DESC", "cost": 36, "id": "damage"},
		{"name_key": &"CHECKPOINT_TRAP_NAME", "description_key": &"CHECKPOINT_TRAP_DESC", "cost": 32, "id": "trap"},
	]
	for option in options:
		var option_button := make_button(text(&"UI_CHECKPOINT_OPTION") % [text(option["name_key"]), option["cost"], text(option["description_key"])], Color("#4a3c2b"))
		option_button.custom_minimum_size = Vector2(760, 64)
		option_button.disabled = mana < int(option["cost"])
		var captured_option: Dictionary = option
		option_button.pressed.connect(func(): buy_checkpoint_option(captured_option))
		overlay_content.add_child(option_button)

	var save_button := make_button(text(&"BUTTON_SAVE_MANA"), Color("#287b6d"))
	save_button.custom_minimum_size = Vector2(460, 50)
	save_button.pressed.connect(advance_to_next_stage)
	overlay_content.add_child(save_button)


func buy_checkpoint_option(option: Dictionary) -> void:
	var cost := int(option["cost"])
	if mana < cost:
		return
	mana -= cost
	match option["id"]:
		"hire":
			defenders.append(make_defender(&"converted_marksman", 2))
		"damage":
			checkpoint_damage_bonus += 0.15
		"trap":
			checkpoint_trap_multiplier *= 0.82
	show_toast(text(&"TOAST_CHECKPOINT_PURCHASED") % [text(option["name_key"]), mana])
	advance_to_next_stage()


func advance_to_next_stage() -> void:
	stage_index += 1
	prepare_stage()
	show_toast(text(&"TOAST_CHECKPOINT_COMPLETE"))


func show_defeat() -> void:
	if phase == Phase.DEFEAT:
		return
	phase = Phase.DEFEAT
	show_final_result(false)


func show_final_result(victory: bool) -> void:
	tactical_pause = true
	overlay.visible = true
	clear_overlay()
	var title := Label.new()
	title.text = text(&"UI_EXPEDITION_VICTORY") if victory else text(&"UI_EXPEDITION_DEFEAT")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", GOLD if victory else DANGER)
	overlay_content.add_child(title)

	var summary := Label.new()
	summary.text = text(&"UI_EXPEDITION_SUMMARY") % [total_kills, mana, active_uses, moves_made, highest_defender_level()]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_theme_font_size_override("font_size", 20)
	summary.add_theme_color_override("font_color", INK)
	overlay_content.add_child(summary)

	var retry := make_button(text(&"BUTTON_RETRY"), Color("#287b6d"))
	retry.custom_minimum_size = Vector2(360, 54)
	retry.pressed.connect(reset_run)
	overlay_content.add_child(retry)


func clear_overlay() -> void:
	for child in overlay_content.get_children():
		child.queue_free()


func update_intel() -> void:
	var plan := get_wave_plan()
	var counts := {"scout": 0, "soldier": 0, "brute": 0, "captain": 0}
	for wave in plan:
		for enemy_type in wave:
			counts[enemy_type] += 1
	var config := get_stage_config()
	var route_names: Array[String] = []
	for pattern in config["routes"]:
		if pattern.size() > 1:
			route_names.append(text(&"ROUTE_BOTH_SHORT"))
		else:
			var route_name := text(&"ROUTE_BOTH_SHORT")
			for route_definition in dungeon_map_definition.get_routes():
				if Array(pattern[0]) == Array(route_definition.get_node_indices()):
					route_name = text(route_definition.get_display_name_key())
					break
			route_names.append(route_name)
	var route_text := " → ".join(route_names)
	var total_enemies: int = int(counts["scout"]) + int(counts["soldier"]) + int(counts["brute"]) + int(counts["captain"])
	intel_label.text = text(&"UI_STAGE_INTEL") % [text(config["name_key"]), difficulty, difficulty_tier_name(), plan.size(), text(config["focus_key"]), total_enemies, counts["scout"], counts["soldier"], counts["brute"], counts["captain"], route_text]


func update_interface() -> void:
	if not status_label:
		return
	var wave_text := text(&"STATUS_READY")
	if phase == Phase.BATTLE:
		wave_text = "%d/%d" % [maxi(0, wave_index + 1), get_wave_plan().size()]
	var next_wave_text := text(&"STATUS_FINAL")
	if phase == Phase.BATTLE and wave_index < get_wave_plan().size() - 1:
		var next_wave_at := 1.0 + float(wave_index + 1) * current_wave_interval()
		next_wave_text = "%ds" % ceili(maxf(0.0, next_wave_at - stage_elapsed))
	status_label.text = text(&"UI_STATUS") % [difficulty, stage_index, max_stage, mana, command_points, command_max, maxi(0, nest_hp), nest_max_hp, wave_text, format_stage_time(stage_elapsed), next_wave_text, enemies.size() + spawn_queue.size()]
	hero_label.text = text(&"UI_HERO_STATUS") % [hero_level, hero_xp, hero_next_xp]

	var choice_count := pending_normal_choices + pending_special_choices
	skill_button.text = text(&"BUTTON_SKILL_CHOICE_COUNT") % choice_count
	skill_button.disabled = phase != Phase.BATTLE or choice_count <= 0 or tactical_pause
	var roar_cost := maxi(4, 10 - int(hero_skill_levels.get("roar_cost", 0)) * 2)
	active_button.text = text(&"BUTTON_DRAGON_ROAR") % [roar_cost, roar_cooldown]
	active_button.disabled = phase != Phase.BATTLE or tactical_pause or roar_cooldown > 0.0 or mana < roar_cost
	start_button.visible = phase == Phase.PREPARATION
	active_button.visible = phase == Phase.BATTLE
	skill_button.visible = phase == Phase.BATTLE
	difficulty_slider.editable = phase == Phase.PREPARATION
	difficulty_label.text = text(&"UI_DIFFICULTY") % difficulty

	for index in room_size_buttons.size():
		var size_data: Dictionary = ROOM_SIZES[int(rooms[index]["size"])]
		if bool(rooms[index]["fixed"]):
			room_size_buttons[index].text = text(&"UI_FIXED_ROOM_CAPACITY") % [text(size_data["name_key"]), size_data["capacity"]]
		else:
			room_size_buttons[index].text = text(&"UI_ROOM_CAPACITY") % [text(size_data["name_key"]), size_data["capacity"]] if bool(rooms[index]["enabled"]) else text(&"UI_NORMAL_CORRIDOR")
		room_size_buttons[index].disabled = phase != Phase.PREPARATION or bool(rooms[index]["fixed"])
		var trap: Dictionary = TRAPS[int(rooms[index]["trap"])]
		trap_buttons[index].text = text(trap["name_key"])
		trap_buttons[index].disabled = phase != Phase.PREPARATION or not bool(rooms[index]["enabled"])

	if phase == Phase.PREPARATION:
		hint_label.text = text(&"HINT_PREPARATION")
	elif phase == Phase.BATTLE:
		hint_label.text = text(&"HINT_BATTLE")
	else:
		hint_label.text = ""


func refresh_buttons() -> void:
	update_interface()


func format_stage_time(seconds: float) -> String:
	var total_seconds := maxi(0, int(floor(seconds)))
	return "%02d:%02d" % [int(total_seconds / 60), total_seconds % 60]


func show_toast(message: String) -> void:
	if toast_label:
		toast_label.text = message
		var tween := create_tween()
		toast_label.modulate = Color.WHITE
		tween.tween_interval(2.5)
		tween.tween_property(toast_label, "modulate", Color(1, 1, 1, 0.28), 0.6)


func defenders_in_room(room_index: int) -> Array[int]:
	var result: Array[int] = []
	for index in defenders.size():
		if defenders[index].room_index == room_index and defenders[index].is_alive():
			result.append(index)
	return result


func has_enemy_in_room(room_index: int) -> bool:
	for enemy in enemies:
		if int(enemy["room"]) == room_index:
			return true
	return false


func map_point(view: Control, node_index: int) -> Vector2:
	var normalized: Vector2 = map_nodes[node_index]
	return Vector2(58.0 + normalized.x * (view.size.x - 170.0), 78.0 + normalized.y * (view.size.y - 118.0))


func grid_point(view: Control, grid_position: Vector2i) -> Vector2:
	var grid_size := dungeon_map_definition.get_grid_size()
	var normalized := Vector2(
		float(grid_position.x) / float(grid_size.x - 1),
		float(grid_position.y) / float(grid_size.y - 1)
	)
	return Vector2(58.0 + normalized.x * (view.size.x - 170.0), 78.0 + normalized.y * (view.size.y - 118.0))


func room_radius(room_index: int) -> float:
	if not bool(rooms[room_index]["enabled"]):
		return 30.0
	return [58.0, 72.0, 91.0][int(rooms[room_index]["size"])]


func enemy_draw_position(view: Control, enemy: Dictionary) -> Vector2:
	var route: Array = enemy["route"]
	var segment := int(enemy["segment"])
	if bool(enemy["at_node"]) or segment >= route.size() - 1:
		return map_point(view, int(route[segment]))
	var from_position := map_point(view, int(route[segment]))
	var to_position := map_point(view, int(route[segment + 1]))
	return from_position.lerp(to_position, clampf(float(enemy["segment_progress"]), 0.0, 1.0))


func draw_battlefield(view: Control) -> void:
	var font := ThemeDB.fallback_font
	view.draw_rect(Rect2(Vector2.ZERO, view.size), Color("#101621"), true)
	view.draw_rect(Rect2(0, 0, view.size.x, 62), Color("#131b27"), true)
	view.draw_line(Vector2(26, 66), Vector2(view.size.x - 26, 66), Color("#344057"), 2)
	view.draw_string(font, Vector2(28, 42), text(&"MAP_INVASION_GUIDE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)

	var grid_size := dungeon_map_definition.get_grid_size()
	for grid_x in range(grid_size.x):
		var grid_start := grid_point(view, Vector2i(grid_x, 0))
		var grid_end := grid_point(view, Vector2i(grid_x, grid_size.y - 1))
		view.draw_line(grid_start, grid_end, Color(0.18, 0.22, 0.29, 0.20), 1)
	for grid_y in range(grid_size.y):
		var grid_start := grid_point(view, Vector2i(0, grid_y))
		var grid_end := grid_point(view, Vector2i(grid_size.x - 1, grid_y))
		view.draw_line(grid_start, grid_end, Color(0.18, 0.22, 0.29, 0.20), 1)

	for slot_index in facility_slot_positions.size():
		var facility_position := grid_point(view, facility_slot_positions[slot_index])
		view.draw_rect(Rect2(facility_position - Vector2(18, 18), Vector2(36, 36)), Color("#18251f"), true)
		view.draw_rect(Rect2(facility_position - Vector2(18, 18), Vector2(36, 36)), Color("#5f8d72"), false, 2)
		view.draw_string(
			font,
			facility_position + Vector2(-48, -24),
			text(facility_slot_name_keys[slot_index]),
			HORIZONTAL_ALIGNMENT_CENTER,
			96,
			11,
			Color("#80b897")
		)

	for edge in map_edges:
		var from_position := map_point(view, edge.x)
		var to_position := map_point(view, edge.y)
		view.draw_line(from_position, to_position, Color("#302b2a"), 18, true)
		view.draw_line(from_position, to_position, Color("#766452"), 5, true)

	draw_selected_sight(view, font)

	var entrance := map_point(view, entrance_node)
	var hero_guard := map_point(view, hero_guard_node)
	var nest := map_point(view, nest_node)
	view.draw_circle(entrance, 31, Color("#421f2a"))
	view.draw_arc(entrance, 31, 0, TAU, 32, DANGER, 3)
	view.draw_string(font, entrance + Vector2(-30, -42), text(&"MAP_ENTRANCE"), HORIZONTAL_ALIGNMENT_CENTER, 60, 17, DANGER)
	view.draw_circle(hero_guard, 34, Color("#1b3540"))
	view.draw_arc(hero_guard, 34, 0, TAU, 32, ACCENT, 3)
	view.draw_string(font, hero_guard + Vector2(-52, -42), text(&"MAP_HERO_GUARD"), HORIZONTAL_ALIGNMENT_CENTER, 104, 14, ACCENT)
	view.draw_circle(nest, 39, Color("#4b2830"))
	view.draw_arc(nest, 39, 0, TAU, 32, GOLD, 3)
	view.draw_string(font, nest + Vector2(-34, 6), text(&"MAP_NEST"), HORIZONTAL_ALIGNMENT_CENTER, 68, 17, GOLD)

	defender_hitboxes.clear()
	room_hitboxes.clear()
	for room_index in rooms.size():
		var center := map_point(view, int(rooms[room_index]["node"]))
		var radius := room_radius(room_index)
		room_hitboxes[room_index] = Rect2(center - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
		if not bool(rooms[room_index]["enabled"]):
			view.draw_circle(center, radius, Color("#181d28"))
			view.draw_arc(center, radius, 0, TAU, 24, Color("#586174"), 2)
			view.draw_string(font, center + Vector2(-55, -40), text(&"MAP_ROOM_CORRIDOR") % text(rooms[room_index]["name_key"]), HORIZONTAL_ALIGNMENT_CENTER, 110, 15, MUTED)
			continue

		var size_data: Dictionary = ROOM_SIZES[int(rooms[room_index]["size"])]
		var tint: Color = [Color("#1b2734"), Color("#202a3b"), Color("#292b40")][int(rooms[room_index]["size"])]
		view.draw_circle(center, radius, tint)
		view.draw_arc(center, radius, 0, TAU, 48, Color("#63718d"), 3)
		view.draw_string(font, center + Vector2(-76, -radius - 10), text(&"MAP_ROOM_STATUS") % [text(rooms[room_index]["name_key"]), text(size_data["name_key"]), defenders_in_room(room_index).size(), size_data["capacity"]], HORIZONTAL_ALIGNMENT_CENTER, 152, 15, INK)

		var trap: Dictionary = TRAPS[int(rooms[room_index]["trap"])]
		var trap_state := text(&"TRAP_STATE_READY")
		if float(rooms[room_index]["trap_active"]) > 0.0:
			trap_state = text(&"TRAP_STATE_ACTIVE") % float(rooms[room_index]["trap_active"])
		elif float(rooms[room_index]["trap_cooldown"]) > 0.0:
			trap_state = text(&"TRAP_STATE_COOLDOWN") % float(rooms[room_index]["trap_cooldown"])
		view.draw_circle(center + Vector2(-7, radius + 13), 6, trap["color"])
		view.draw_string(font, center + Vector2(4, radius + 18), text(&"MAP_TRAP_STATUS") % [text(trap["name_key"]), trap_state], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, trap["color"])

		var unit_indices := defenders_in_room(room_index)
		for local_index in unit_indices.size():
			var unit_index := unit_indices[local_index]
			var unit := defenders[unit_index]
			var definition := unit.get_definition()
			var position := defender_draw_position(center, room_index, local_index, unit_indices.size())
			var unit_radius := 19.0
			var unit_color: Color = ROLE_COLORS[definition.get_role()]
			if unit.flash_duration > 0.0:
				unit_color = Color.WHITE
			if selected_defender == unit_index:
				view.draw_circle(position, unit_radius + 6, GOLD)
			view.draw_circle(position, unit_radius + 3, Color("#0d121a"))
			view.draw_circle(position, unit_radius, unit_color)
			var hp_ratio := clampf(unit.current_health / definition.get_maximum_health(), 0.0, 1.0)
			view.draw_rect(Rect2(position + Vector2(-21, 23), Vector2(42, 5)), Color("#3c1d26"), true)
			view.draw_rect(Rect2(position + Vector2(-21, 23), Vector2(42 * hp_ratio, 5)), Color("#61d18b"), true)
			view.draw_string(font, position + Vector2(-38, -27), text(&"MAP_UNIT_LEVEL") % [text(definition.get_display_name_key()), unit.level], HORIZONTAL_ALIGNMENT_CENTER, 76, 11, INK)
			view.draw_string(font, position + Vector2(-31, 4), text(CharacterRole.get_display_name_key(definition.get_role())), HORIZONTAL_ALIGNMENT_CENTER, 62, 10, Color("#10131a"))
			if unit.reposition_cooldown > 0.0:
				view.draw_string(font, position + Vector2(-24, 40), text(&"MAP_MOVE_COOLDOWN") % unit.reposition_cooldown, HORIZONTAL_ALIGNMENT_CENTER, 48, 10, MUTED)
			defender_hitboxes[unit_index] = Rect2(position - Vector2(28, 32), Vector2(56, 70))

	for enemy in enemies:
		var position := enemy_draw_position(view, enemy)
		var offset_seed := int(enemy["id"]) % 5
		position += Vector2((offset_seed - 2) * 7.0, ((int(enemy["id"]) / 5) % 3 - 1) * 9.0)
		var enemy_color: Color = enemy["color"]
		view.draw_circle(position, 16, Color("#10131a"))
		view.draw_circle(position, 13, enemy_color)
		if bool(enemy["blocked"]):
			view.draw_arc(position, 19, 0, TAU, 24, GOLD, 2)
		var hp_ratio := clampf(float(enemy["hp"]) / float(enemy["max_hp"]), 0.0, 1.0)
		view.draw_rect(Rect2(position + Vector2(-16, -22), Vector2(32, 4)), Color("#401d24"), true)
		view.draw_rect(Rect2(position + Vector2(-16, -22), Vector2(32 * hp_ratio, 4)), DANGER, true)

	if tactical_pause and phase == Phase.BATTLE:
		view.draw_rect(Rect2(Vector2.ZERO, view.size), Color(0.02, 0.03, 0.05, 0.45), true)
		view.draw_string(font, Vector2(view.size.x * 0.5 - 70, 52), text(&"MAP_BATTLE_PAUSED"), HORIZONTAL_ALIGNMENT_CENTER, 140, 18, GOLD)


func draw_selected_sight(view: Control, font: Font) -> void:
	if selected_defender < 0 or selected_defender >= defenders.size():
		return
	var unit := defenders[selected_defender]
	if not unit.is_alive():
		return
	var definition := unit.get_definition()
	var attack_range := definition.get_attack_range()
	if definition.get_role() == CharacterRole.Type.ARCHER and unit.level >= 3:
		attack_range += 0.10
	var unit_node := int(rooms[unit.room_index]["node"])
	var center := map_point(view, unit_node)
	if attack_range <= 0.0:
		view.draw_string(font, center + Vector2(-60, -112), text(&"MAP_HEAL_RANGE"), HORIZONTAL_ALIGNMENT_CENTER, 120, 13, ACCENT)
		return
	for edge in map_edges:
		var neighbor := -1
		if edge.x == unit_node:
			neighbor = edge.y
		elif edge.y == unit_node:
			neighbor = edge.x
		if neighbor < 0:
			continue
		var normalized_length: float = map_nodes[unit_node].distance_to(map_nodes[neighbor])
		var fraction: float = minf(1.0, attack_range / maxf(0.001, normalized_length))
		var endpoint: Vector2 = center.lerp(map_point(view, neighbor), fraction)
		view.draw_line(center, endpoint, Color(0.40, 0.94, 0.82, 0.34), 12, true)
		view.draw_line(center, endpoint, ACCENT, 2, true)
	view.draw_circle(center, 7, ACCENT)
	view.draw_string(font, center + Vector2(-70, -112), text(&"MAP_SIGHT_RANGE") % [text(CharacterRole.get_display_name_key(definition.get_role())), attack_range], HORIZONTAL_ALIGNMENT_CENTER, 140, 13, ACCENT)


func defender_draw_position(center: Vector2, room_index: int, local_index: int, count: int) -> Vector2:
	var columns := mini(3, count)
	var rows := ceili(float(count) / float(columns))
	var row := local_index / columns
	var column := local_index % columns
	var gap := 45.0 if int(rooms[room_index]["size"]) >= 1 else 38.0
	var start_x := center.x - gap * float(columns - 1) * 0.5
	var start_y := center.y - gap * float(rows - 1) * 0.5
	return Vector2(start_x + column * gap, start_y + row * gap)


func on_battlefield_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT:
		return
	if tactical_pause or phase not in [Phase.PREPARATION, Phase.BATTLE]:
		return
	var click: Vector2 = event.position
	for unit_index in defender_hitboxes:
		if defender_hitboxes[unit_index].has_point(click):
			selected_defender = int(unit_index)
			show_toast(text(&"TOAST_DEFENDER_SELECTED") % text(defenders[selected_defender].get_definition().get_display_name_key()))
			battlefield.queue_redraw()
			return

	if selected_defender >= 0:
		for room_index in room_hitboxes:
			if room_hitboxes[room_index].has_point(click):
				move_selected_defender(room_index)
				return


func move_selected_defender(target_room: int) -> void:
	if selected_defender < 0 or selected_defender >= defenders.size():
		return
	var unit := defenders[selected_defender]
	if not unit.is_alive():
		return
	var old_room := unit.room_index
	if old_room == target_room:
		selected_defender = -1
		return
	if not bool(rooms[target_room]["enabled"]):
		show_toast(text(&"TOAST_CANNOT_PLACE_IN_CORRIDOR"))
		return
	var capacity := int(ROOM_SIZES[int(rooms[target_room]["size"])]["capacity"])
	if defenders_in_room(target_room).size() >= capacity:
		show_toast(text(&"TOAST_ROOM_FULL"))
		return
	if phase == Phase.BATTLE:
		if unit.reposition_cooldown > 0.0:
			show_toast(text(&"TOAST_REPOSITION_COOLDOWN") % [text(unit.get_definition().get_display_name_key()), unit.reposition_cooldown])
			return
		var cost := maxi(1, graph_distance(int(rooms[old_room]["node"]), int(rooms[target_room]["node"])))
		if command_points < cost:
			show_toast(text(&"TOAST_NOT_ENOUGH_REPOSITION") % cost)
			return
		command_points -= cost
		moves_made += 1
		unit.reposition_cooldown = CharacterRole.get_reposition_cooldown(unit.get_definition().get_role())
	unit.room_index = target_room
	show_toast(text(&"TOAST_REPOSITIONED") % [text(unit.get_definition().get_display_name_key()), target_room + 1])
	selected_defender = -1
