extends Control

enum Phase { PREPARATION, BATTLE, CHECKPOINT, VICTORY, DEFEAT }

const REFERENCE_DIFFICULTY := 35

const ROOM_SIZES := [
	{"name": "작은 방", "capacity": 3, "front": 1, "back": 2},
	{"name": "중간 방", "capacity": 5, "front": 2, "back": 3},
	{"name": "큰 방", "capacity": 9, "front": 4, "back": 5},
]

const TRAPS := [
	{"name": "함정 없음", "duration": 0.0, "cooldown": 0.0, "capacity": 0, "color": Color("#596273")},
	{"name": "가시판", "duration": 0.25, "cooldown": 4.0, "capacity": 3, "color": Color("#e7b657")},
	{"name": "끈끈이 늪", "duration": 3.0, "cooldown": 9.0, "capacity": 4, "color": Color("#71c88b")},
	{"name": "화염 분사", "duration": 2.5, "cooldown": 8.0, "capacity": 5, "color": Color("#ff744d")},
]

const MAP_NODES := [
	Vector2(0.02, 0.50), # 입구
	Vector2(0.23, 0.50), # 갈림길
	Vector2(0.47, 0.16), # 상단 길
	Vector2(0.47, 0.84), # 하단 길
	Vector2(0.72, 0.50), # 합류지
	Vector2(0.98, 0.50), # 둥지
]

const MAP_EDGES := [
	Vector2i(0, 1), Vector2i(1, 2), Vector2i(1, 3),
	Vector2i(2, 4), Vector2i(3, 4), Vector2i(4, 5),
]

const ROOM_NODES := [1, 2, 3, 4]
const ROOM_NAMES := ["갈림길", "상단 굴", "하단 굴", "합류지"]

const ROLE_COLORS := {
	"탱커": Color("#65a6ff"),
	"근접": Color("#ff7b68"),
	"힐러": Color("#69dca1"),
	"궁수": Color("#f5ca64"),
	"마법사": Color("#b993ff"),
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
var defenders: Array[Dictionary] = []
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
	initialize_rooms()
	initialize_defenders()
	build_interface()
	reset_run()


func initialize_rooms() -> void:
	rooms.clear()
	var initial_sizes := [0, 1, 1, 2]
	for index in ROOM_NODES.size():
		rooms.append({
			"name": ROOM_NAMES[index],
			"node": ROOM_NODES[index],
			"size": initial_sizes[index],
			"enabled": true,
			"trap": 0,
			"trap_active": 0.0,
			"trap_cooldown": 0.0,
			"trap_tick": 0.0,
		})


func initialize_defenders() -> void:
	defenders = [
		make_defender("바위턱", "탱커", 0, 230.0, 8.0, 1.15, 2, 0.08),
		make_defender("붉은발톱", "근접", 0, 125.0, 18.0, 0.85, 1, 0.11),
		make_defender("새싹사제", "힐러", 1, 95.0, 0.0, 1.65, 0, 0.0),
		make_defender("잿빛눈", "궁수", 1, 90.0, 13.0, 0.72, 0, 0.36),
		make_defender("룬불꽃", "마법사", 2, 82.0, 24.0, 1.55, 0, 0.29),
		make_defender("긴귀", "궁수", 3, 90.0, 13.0, 0.72, 0, 0.36),
	]


func make_defender(unit_name: String, role: String, room_index: int, hp: float, damage: float, attack_cd: float, block: int, attack_range: float) -> Dictionary:
	return {
		"name": unit_name,
		"role": role,
		"room": room_index,
		"max_hp": hp,
		"hp": hp,
		"damage": damage,
		"attack_cd": attack_cd,
		"attack_timer": rng.randf_range(0.0, attack_cd),
		"block": block,
		"range": attack_range,
		"level": 1,
		"xp": 0,
		"next_xp": 5,
		"move_cd": 0.0,
		"alive": true,
		"flash": 0.0,
	}


func build_interface() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var title := Label.new()
	title.text = "NEST COMMAND // 전투 프로토타입"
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
		room_card.custom_minimum_size = Vector2(210, 78)
		var room_title := Label.new()
		room_title.text = "%s 설정" % ROOM_NAMES[index]
		room_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		room_title.add_theme_color_override("font_color", MUTED)
		room_card.add_child(room_title)

		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 6)
		room_card.add_child(row)

		var size_button := make_button("", Color("#37455f"))
		size_button.custom_minimum_size = Vector2(90, 40)
		var captured_room := index
		size_button.pressed.connect(func(): cycle_room_size(captured_room))
		row.add_child(size_button)
		room_size_buttons.append(size_button)

		var trap_button := make_button("", Color("#59443a"))
		trap_button.custom_minimum_size = Vector2(105, 40)
		trap_button.pressed.connect(func(): cycle_trap(captured_room))
		row.add_child(trap_button)
		trap_buttons.append(trap_button)
		room_row.add_child(room_card)

	var action_column := VBoxContainer.new()
	action_column.custom_minimum_size = Vector2(490, 78)
	var action_row := HBoxContainer.new()
	action_row.alignment = BoxContainer.ALIGNMENT_CENTER
	action_row.add_theme_constant_override("separation", 8)
	action_column.add_child(action_row)

	start_button = make_button("침입 시작", Color("#287b6d"))
	start_button.custom_minimum_size = Vector2(118, 46)
	start_button.pressed.connect(start_battle)
	action_row.add_child(start_button)

	active_button = make_button("용의 포효", Color("#8f493e"))
	active_button.custom_minimum_size = Vector2(118, 46)
	active_button.pressed.connect(use_roar)
	action_row.add_child(active_button)

	skill_button = make_button("스킬 선택", Color("#66519b"))
	skill_button.custom_minimum_size = Vector2(118, 46)
	skill_button.pressed.connect(open_skill_choice)
	action_row.add_child(skill_button)

	var reset_button := make_button("처음부터", Color("#3b4352"))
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
	show_toast("적 정보를 확인하고 방·함정·초기 배치를 정하세요.")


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
		unit["hp"] = unit["max_hp"]
		unit["alive"] = true
		unit["level"] = 1
		unit["xp"] = 0
		unit["next_xp"] = 5
		unit["move_cd"] = 0.0
		unit["attack_timer"] = rng.randf_range(0.0, float(unit["attack_cd"]))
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
		show_toast("방 구조는 전투 전에만 바꿀 수 있습니다.")
		return
	var occupant_count := defenders_in_room(room_index).size()
	if not bool(rooms[room_index]["enabled"]):
		rooms[room_index]["enabled"] = true
		rooms[room_index]["size"] = 0
		show_toast("%s에 작은 방을 만들었습니다." % rooms[room_index]["name"])
	elif int(rooms[room_index]["size"]) < ROOM_SIZES.size() - 1:
		rooms[room_index]["size"] = int(rooms[room_index]["size"]) + 1
		show_toast("%s: %s" % [rooms[room_index]["name"], ROOM_SIZES[int(rooms[room_index]["size"])]["name"]])
	elif occupant_count == 0:
		rooms[room_index]["enabled"] = false
		rooms[room_index]["trap"] = 0
		show_toast("%s을(를) 일반 통로로 바꿨습니다." % rooms[room_index]["name"])
	else:
		var smallest_fitting := 0
		while smallest_fitting < ROOM_SIZES.size() - 1 and int(ROOM_SIZES[smallest_fitting]["capacity"]) < occupant_count:
			smallest_fitting += 1
		rooms[room_index]["size"] = smallest_fitting
		show_toast("유닛이 있어 통로로 바꿀 수 없습니다. %s로 순환했습니다." % ROOM_SIZES[smallest_fitting]["name"])
	refresh_buttons()
	battlefield.queue_redraw()


func cycle_trap(room_index: int) -> void:
	if phase != Phase.PREPARATION:
		show_toast("함정은 전투 전에만 설치할 수 있습니다.")
		return
	if not bool(rooms[room_index]["enabled"]):
		show_toast("먼저 교차 지점을 방으로 만들어야 합니다.")
		return
	rooms[room_index]["trap"] = (int(rooms[room_index]["trap"]) + 1) % TRAPS.size()
	var trap: Dictionary = TRAPS[int(rooms[room_index]["trap"])]
	show_toast("방 %d: %s 설치" % [room_index + 1, trap["name"]])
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
	show_toast("침입이 시작됐습니다. 유닛을 눌러 즉시 재배치하세요.")
	refresh_buttons()


func set_difficulty(value: float) -> void:
	if phase != Phase.PREPARATION:
		if difficulty_slider:
			difficulty_slider.set_value_no_signal(difficulty)
		return
	difficulty = clampi(int(round(value)), 1, 100)
	update_intel()
	refresh_buttons()
	show_toast("난이도 %d — %s" % [difficulty, difficulty_tier_name()])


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
		unit["move_cd"] = maxf(0.0, float(unit["move_cd"]) - delta)
		unit["flash"] = maxf(0.0, float(unit["flash"]) - delta)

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
	show_toast("웨이브 %d/%d — 입구에서 %s 경로로 침입 · 재배치 포인트 +3" % [wave_index + 1, plan.size(), wave_route_name()])


func wave_route_patterns() -> Array:
	var patterns: Array = get_stage_config()["routes"]
	return patterns[clampi(wave_index, 0, patterns.size() - 1)]


func wave_route_name() -> String:
	var pattern := wave_route_patterns()
	if pattern.size() > 1:
		return "상·하단 양쪽"
	return "상단" if int(pattern[0][2]) == 2 else "하단"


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
	var count_scale := difficulty_modifier(0.60, 1.35, 0.90)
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


func difficulty_tier_name() -> String:
	if difficulty <= 20:
		return "입문 · 배치 중심"
	if difficulty <= 40:
		return "일반 · 기본 전술"
	if difficulty <= 60:
		return "도전 · 적극 조작"
	if difficulty <= 80:
		return "전문 · 상성 대응"
	if difficulty < 100:
		return "극한 · 최적화 필요"
	return "100 · 완전 공략"


func get_stage_config() -> Dictionary:
	var upper := [0, 1, 2, 4, 5]
	var lower := [0, 1, 3, 4, 5]
	if stage_index == 1:
		return {
			"name": "갈라진 침입로",
			"focus": "상·하단 경로 예고를 보고 부대를 재배치하는 스테이지",
			"wave_interval": 60.0,
			"spawn_window": 22.0,
			"enemy_hp_scale": 1.90,
			"enemy_damage_scale": 1.45,
			"enemy_speed_scale": 1.12,
			"routes": [[upper], [lower], [upper, lower], [upper], [upper, lower]],
			"waves": [
				build_wave([["scout", 16]]),
				build_wave([["scout", 12], ["soldier", 8]]),
				build_wave([["scout", 12], ["soldier", 12], ["brute", 4]]),
				build_wave([["soldier", 14], ["brute", 8]]),
				build_wave([["captain", 3], ["soldier", 12], ["brute", 8]]),
			],
		}
	return {
		"name": "중갑 행렬",
		"focus": "저지 수가 높은 탱커로 중갑 적을 오래 붙잡는 스테이지",
		"wave_interval": 42.0,
		"spawn_window": 22.0,
		"enemy_hp_scale": 2.10,
		"enemy_damage_scale": 1.55,
		"enemy_speed_scale": 1.10,
		"routes": [[lower], [upper], [upper, lower], [lower], [upper], [lower], [upper, lower]],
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


func current_wave_interval() -> float:
	return float(get_stage_config()["wave_interval"])


func current_spawn_window() -> float:
	return float(get_stage_config()["spawn_window"]) * difficulty_modifier(1.30, 0.78, 0.90)


func build_wave(parts: Array) -> Array[String]:
	var result: Array[String] = []
	for part in parts:
		for ignored in int(part[1]):
			result.append(String(part[0]))
	return result


func spawn_enemy(enemy_type: String) -> void:
	var data := enemy_data(enemy_type)
	var config := get_stage_config()
	var hp_scale := float(config["enemy_hp_scale"]) * difficulty_modifier(0.63, 1.55, 1.15)
	var damage_scale := float(config["enemy_damage_scale"]) * difficulty_modifier(0.60, 1.50, 1.10)
	var speed_scale := float(config["enemy_speed_scale"]) * difficulty_modifier(0.88, 1.15)
	var patterns := wave_route_patterns()
	var route: Array = patterns[spawn_route_cursor % patterns.size()].duplicate()
	spawn_route_cursor += 1
	enemy_serial += 1
	enemies.append({
		"id": enemy_serial,
		"type": enemy_type,
		"name": data["name"],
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
			return {"name": "정찰병", "hp": 42.0, "speed": 0.085, "damage": 4.0, "reward": 0, "xp": 4, "nest_damage": 1, "color": Color("#e9c86c")}
		"soldier":
			return {"name": "검사", "hp": 92.0, "speed": 0.055, "damage": 7.0, "reward": 1, "xp": 7, "nest_damage": 1, "color": Color("#e98168")}
		"brute":
			return {"name": "중갑병", "hp": 195.0, "speed": 0.032, "damage": 11.0, "reward": 2, "xp": 13, "nest_damage": 2, "color": Color("#a88d7b")}
		_:
			return {"name": "대장", "hp": 390.0, "speed": 0.025, "damage": 15.0, "reward": 5, "xp": 28, "nest_damage": 3, "color": Color("#e34f65")}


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
				if blocker_index >= 0 and bool(defenders[blocker_index]["alive"]):
					defenders[blocker_index]["hp"] = float(defenders[blocker_index]["hp"]) - float(enemy["damage"])
					defenders[blocker_index]["flash"] = 0.18
					if float(defenders[blocker_index]["hp"]) <= 0.0:
						defenders[blocker_index]["alive"] = false
						show_toast("%s 전투 불능! 방어선이 열립니다." % defenders[blocker_index]["name"])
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
			var segment_length := maxf(0.01, MAP_NODES[from_node].distance_to(MAP_NODES[to_node]))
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
			show_toast("%s이(가) 둥지에 도달했습니다!" % enemies[index]["name"])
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


func effective_block(unit: Dictionary) -> int:
	if not bool(unit["alive"]):
		return 0
	var amount := int(unit["block"])
	if unit["role"] == "탱커" and int(unit["level"]) >= 3:
		amount += 1
	return amount


func update_defenders(delta: float) -> void:
	for unit_index in defenders.size():
		var unit := defenders[unit_index]
		if not bool(unit["alive"]):
			continue
		unit["attack_timer"] = float(unit["attack_timer"]) - delta
		if float(unit["attack_timer"]) > 0.0:
			continue

		if unit["role"] == "힐러":
			perform_heal(unit_index)
		else:
			perform_attack(unit_index)
		var haste := 0.88 if int(unit["level"]) >= 5 else 1.0
		unit["attack_timer"] = float(unit["attack_cd"]) * haste


func perform_heal(unit_index: int) -> void:
	var healer := defenders[unit_index]
	var candidates: Array[int] = []
	for ally_index in defenders_in_room(int(healer["room"])):
		if float(defenders[ally_index]["hp"]) < float(defenders[ally_index]["max_hp"]):
			candidates.append(ally_index)
	if candidates.is_empty():
		return
	candidates.sort_custom(func(a, b): return float(defenders[a]["hp"]) / float(defenders[a]["max_hp"]) < float(defenders[b]["hp"]) / float(defenders[b]["max_hp"]))
	var target := defenders[candidates[0]]
	var heal_amount := 14.0 * (1.0 + float(healer["level"] - 1) * 0.07 + healing_bonus)
	if int(healer["level"]) >= 3:
		for ally_index in defenders_in_room(int(healer["room"])):
			defenders[ally_index]["hp"] = minf(float(defenders[ally_index]["max_hp"]), float(defenders[ally_index]["hp"]) + heal_amount * 0.35)
	target["hp"] = minf(float(target["max_hp"]), float(target["hp"]) + heal_amount)


func perform_attack(unit_index: int) -> void:
	var unit := defenders[unit_index]
	var target_candidates: Array[Dictionary] = []
	var attack_range := float(unit["range"])
	if unit["role"] == "궁수" and int(unit["level"]) >= 3:
		attack_range += 0.10
	var unit_node := int(rooms[int(unit["room"])]["node"])
	for enemy in enemies:
		if enemy_is_visible(unit_node, enemy, attack_range):
			target_candidates.append(enemy)
	if target_candidates.is_empty():
		return
	target_candidates.sort_custom(func(a, b): return enemy_route_progress(a) > enemy_route_progress(b))

	var damage := float(unit["damage"]) * (1.0 + float(unit["level"] - 1) * 0.065 + global_damage_bonus + float(hero_level - 1) * 0.015)
	if unit["role"] == "근접" and int(unit["level"]) >= 5 and rng.randf() < 0.28:
		damage *= 1.8
	var hit_count := 1
	if unit["role"] == "마법사" and int(unit["level"]) >= 3:
		hit_count = 3
	if unit["role"] == "궁수" and int(unit["level"]) >= 8:
		hit_count = 2
	for index in mini(hit_count, target_candidates.size()):
		target_candidates[index]["hp"] = float(target_candidates[index]["hp"]) - damage
		target_candidates[index]["last_hit"] = unit_index


func enemy_normalized_position(enemy: Dictionary) -> Vector2:
	var route: Array = enemy["route"]
	var segment := int(enemy["segment"])
	if bool(enemy["at_node"]) or segment >= route.size() - 1:
		return MAP_NODES[int(route[segment])]
	return MAP_NODES[int(route[segment])].lerp(MAP_NODES[int(route[segment + 1])], clampf(float(enemy["segment_progress"]), 0.0, 1.0))


func nodes_are_connected(first_node: int, second_node: int) -> bool:
	for edge in MAP_EDGES:
		if (edge.x == first_node and edge.y == second_node) or (edge.y == first_node and edge.x == second_node):
			return true
	return false


func enemy_is_visible(unit_node: int, enemy: Dictionary, attack_range: float) -> bool:
	var route: Array = enemy["route"]
	var segment := int(enemy["segment"])
	var enemy_position := enemy_normalized_position(enemy)
	if MAP_NODES[unit_node].distance_to(enemy_position) > attack_range:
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
			for edge in MAP_EDGES:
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
			show_toast("방 %d의 %s 발동!" % [room_index + 1, trap["name"]])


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
		if not bool(unit["alive"]):
			continue
		var gained := 1
		if int(unit["room"]) == int(enemy["room"]):
			gained += 2
		if unit_index == killer_index:
			gained += 1
		if int(unit["level"]) < highest_defender_level() - 1:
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
		show_toast("주인공 레벨 %d! 스킬 선택권이 쌓였습니다." % hero_level)


func add_defender_xp(unit_index: int, amount: int) -> void:
	var unit := defenders[unit_index]
	unit["xp"] = int(unit["xp"]) + amount
	while int(unit["xp"]) >= int(unit["next_xp"]) and int(unit["level"]) < 20:
		unit["xp"] = int(unit["xp"]) - int(unit["next_xp"])
		unit["level"] = int(unit["level"]) + 1
		unit["next_xp"] = 7 + int(unit["level"]) * 3
		if int(unit["level"]) in [3, 5, 8, 11, 15, 20]:
			show_toast("%s Lv.%d — %s" % [unit["name"], unit["level"], defender_unlock_text(unit)])


func defender_unlock_text(unit: Dictionary) -> String:
	var level := int(unit["level"])
	if level == 3:
		match unit["role"]:
			"탱커": return "저지 수 +1"
			"힐러": return "방 전체 회복"
			"궁수": return "복도 사정거리 증가"
			"마법사": return "최대 3명 범위 공격"
			_: return "공격 능력 강화"
	if level == 5:
		return "공격·회복 속도 증가"
	if level == 8:
		return "역할 고유 능력 강화"
	if level == 11:
		return "첫 스킬 진화"
	if level == 15:
		return "고유 패시브 활성화"
	return "최종 전투 각성"


func highest_defender_level() -> int:
	var result := 1
	for unit in defenders:
		if bool(unit["alive"]):
			result = maxi(result, int(unit["level"]))
	return result


func use_roar() -> void:
	if phase != Phase.BATTLE or tactical_pause:
		return
	var cost := maxi(4, 10 - int(hero_skill_levels.get("roar_cost", 0)) * 2)
	if roar_cooldown > 0.0:
		show_toast("용의 포효 쿨타임이 %.1f초 남았습니다." % roar_cooldown)
		return
	if mana < cost:
		show_toast("마력이 부족합니다. 필요 마력: %d" % cost)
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
	show_toast("용의 포효! 모든 적을 밀어내고 피해를 입혔습니다.")


func open_skill_choice() -> void:
	if phase != Phase.BATTLE or tactical_pause:
		return
	if pending_normal_choices + pending_special_choices <= 0:
		show_toast("사용 가능한 스킬 선택권이 없습니다.")
		return
	var special := pending_special_choices > 0
	tactical_pause = pause_during_skill_choice
	overlay.visible = true
	clear_overlay()

	var title := Label.new()
	title.text = "특별 각성 선택" if special else "스킬 선택"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", GOLD if special else ACCENT)
	overlay_content.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "현재 보유: 일반 %d · 특별 %d   |   아래 설정은 다음 선택 화면에도 유지됩니다." % [pending_normal_choices, pending_special_choices]
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", MUTED)
	overlay_content.add_child(subtitle)

	var pause_toggle := CheckButton.new()
	pause_toggle.text = "스킬 선택 중 전투 일시정지"
	pause_toggle.button_pressed = pause_during_skill_choice
	pause_toggle.custom_minimum_size = Vector2(420, 42)
	pause_toggle.add_theme_font_size_override("font_size", 17)
	pause_toggle.add_theme_color_override("font_color", INK)
	pause_toggle.toggled.connect(set_skill_choice_pause)
	overlay_content.add_child(pause_toggle)

	var choices := get_skill_choices(5 if special else 3, special)
	for skill in choices:
		var current_level := int(hero_skill_levels.get(skill["id"], 0))
		var choice_button := make_button("%s  %s\n%s" % [skill["name"], "Lv.%d → Lv.%d" % [current_level, current_level + 1], skill["description"]], Color("#3d355a") if special else Color("#294f55"))
		choice_button.custom_minimum_size = Vector2(760, 66)
		var captured_skill: Dictionary = skill
		choice_button.pressed.connect(func(): select_skill(captured_skill, special))
		overlay_content.add_child(choice_button)

	var close_button := make_button("나중에 선택", Color("#343b48"))
	close_button.custom_minimum_size = Vector2(220, 42)
	close_button.pressed.connect(close_skill_overlay)
	overlay_content.add_child(close_button)


func get_skill_choices(count: int, special: bool) -> Array[Dictionary]:
	var pool: Array[Dictionary] = [
		{"id": "roar_power", "name": "거센 포효", "description": "용의 포효 피해량이 35% 증가합니다.", "max": 4},
		{"id": "roar_cooldown", "name": "짧은 호흡", "description": "용의 포효 쿨타임이 12% 감소합니다.", "max": 4},
		{"id": "roar_cost", "name": "마력 절약", "description": "용의 포효 마력 비용이 2 감소합니다.", "max": 3},
		{"id": "army_damage", "name": "군단 훈련", "description": "모든 수비대의 피해량이 12% 증가합니다.", "max": 5},
		{"id": "trap_mastery", "name": "함정 숙련", "description": "함정 쿨타임이 10% 감소합니다.", "max": 4},
		{"id": "healing", "name": "생명의 숨결", "description": "회복량이 22% 증가합니다.", "max": 4},
		{"id": "command", "name": "재배치 훈련", "description": "최대 재배치 포인트와 현재 포인트가 2 증가합니다.", "max": 4},
		{"id": "mana_hunt", "name": "마력 사냥", "description": "적 처치 시 평균 마력 획득량이 증가합니다.", "max": 3},
	]
	if special:
		pool.append_array([
			{"id": "army_damage", "name": "군단 각성", "description": "모든 수비대의 피해를 크게 강화합니다.", "max": 5},
			{"id": "roar_power", "name": "고대룡의 포효", "description": "용의 포효를 크게 강화합니다.", "max": 4},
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
	show_toast("%s 획득!" % skill["name"])
	close_skill_overlay()


func close_skill_overlay() -> void:
	overlay.visible = false
	tactical_pause = false


func set_skill_choice_pause(enabled: bool) -> void:
	pause_during_skill_choice = enabled
	tactical_pause = enabled
	show_toast("스킬 선택 중 전투를 일시정지합니다." if enabled else "스킬을 고르는 동안에도 전투가 진행됩니다.")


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
	title.text = "스테이지 %d 방어 성공" % stage_index
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", GOLD)
	overlay_content.add_child(title)

	var result := Label.new()
	result.text = "제압 %d명 · 둥지 체력 %d/%d · 클리어 보상 +15 마력\n현재 마력 %d — 하나를 선택하거나 마력을 아낄 수 있습니다." % [stage_kills, nest_hp, nest_max_hp, mana]
	result.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	result.add_theme_font_size_override("font_size", 17)
	result.add_theme_color_override("font_color", INK)
	overlay_content.add_child(result)

	var options := [
		{"name": "포로 궁수 영입", "description": "궁수 한 명을 수비대에 추가", "cost": 40, "id": "hire"},
		{"name": "몬스터 전투 훈련", "description": "이 원정 동안 모든 수비대 피해 +15%", "cost": 36, "id": "damage"},
		{"name": "함정 공방 강화", "description": "이 원정 동안 모든 함정 쿨타임 -18%", "cost": 32, "id": "trap"},
	]
	for option in options:
		var option_button := make_button("%s  —  %d 마력\n%s" % [option["name"], option["cost"], option["description"]], Color("#4a3c2b"))
		option_button.custom_minimum_size = Vector2(760, 64)
		option_button.disabled = mana < int(option["cost"])
		var captured_option: Dictionary = option
		option_button.pressed.connect(func(): buy_checkpoint_option(captured_option))
		overlay_content.add_child(option_button)

	var save_button := make_button("마력을 아끼고 다음 스테이지 준비", Color("#287b6d"))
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
			defenders.append(make_defender("전향한 명사수", "궁수", 2, 88.0, 15.0, 0.78, 0, 0.36))
		"damage":
			checkpoint_damage_bonus += 0.15
		"trap":
			checkpoint_trap_multiplier *= 0.82
	show_toast("%s 완료. 남은 마력 %d" % [option["name"], mana])
	advance_to_next_stage()


func advance_to_next_stage() -> void:
	stage_index += 1
	prepare_stage()
	show_toast("점검 완료. 두 번째 침입 정보를 확인하세요.")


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
	title.text = "원정 방어 성공" if victory else "둥지가 함락되었습니다"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", GOLD if victory else DANGER)
	overlay_content.add_child(title)

	var summary := Label.new()
	summary.text = "총 제압: %d명\n남은 마력: %d\n액티브 사용: %d회\n즉시 재배치: %d회\n최고 몬스터 레벨: %d\n\n플레이 후 docs/PLAYTEST.md의 질문에 답해보세요." % [total_kills, mana, active_uses, moves_made, highest_defender_level()]
	summary.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary.add_theme_font_size_override("font_size", 20)
	summary.add_theme_color_override("font_color", INK)
	overlay_content.add_child(summary)

	var retry := make_button("처음부터 다시 시험", Color("#287b6d"))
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
			route_names.append("양쪽")
		else:
			route_names.append("상단" if int(pattern[0][2]) == 2 else "하단")
	var route_text := " → ".join(route_names)
	var total_enemies: int = int(counts["scout"]) + int(counts["soldier"]) + int(counts["brute"]) + int(counts["captain"])
	intel_label.text = "%s · 난이도 %d [%s] · %d웨이브  |  중점: %s\n총 %d명 · 정찰 %d · 검사 %d · 중갑 %d · 대장 %d  |  경로: %s" % [config["name"], difficulty, difficulty_tier_name(), plan.size(), config["focus"], total_enemies, counts["scout"], counts["soldier"], counts["brute"], counts["captain"], route_text]


func update_interface() -> void:
	if not status_label:
		return
	var wave_text := "준비"
	if phase == Phase.BATTLE:
		wave_text = "%d/%d" % [maxi(0, wave_index + 1), get_wave_plan().size()]
	var next_wave_text := "최종"
	if phase == Phase.BATTLE and wave_index < get_wave_plan().size() - 1:
		var next_wave_at := 1.0 + float(wave_index + 1) * current_wave_interval()
		next_wave_text = "%ds" % ceili(maxf(0.0, next_wave_at - stage_elapsed))
	status_label.text = "D%d · S%d/%d  ◆ 마력 %d  ◆ 재배치 %d/%d  ◆ 둥지 %d/%d  ◆ W %s  ◆ %s  ◆ 다음 %s  ◆ 적 %d" % [difficulty, stage_index, max_stage, mana, command_points, command_max, maxi(0, nest_hp), nest_max_hp, wave_text, format_stage_time(stage_elapsed), next_wave_text, enemies.size() + spawn_queue.size()]
	hero_label.text = "둥지의 주인 Lv.%d  XP %d/%d\n고정 패시브: 수비대 공격 강화 · 액티브: 용의 포효" % [hero_level, hero_xp, hero_next_xp]

	var choice_count := pending_normal_choices + pending_special_choices
	skill_button.text = "스킬 선택 ×%d" % choice_count
	skill_button.disabled = phase != Phase.BATTLE or choice_count <= 0 or tactical_pause
	var roar_cost := maxi(4, 10 - int(hero_skill_levels.get("roar_cost", 0)) * 2)
	active_button.text = "용의 포효\n%d 마력 · %.1f초" % [roar_cost, roar_cooldown]
	active_button.disabled = phase != Phase.BATTLE or tactical_pause or roar_cooldown > 0.0 or mana < roar_cost
	start_button.visible = phase == Phase.PREPARATION
	active_button.visible = phase == Phase.BATTLE
	skill_button.visible = phase == Phase.BATTLE
	difficulty_slider.editable = phase == Phase.PREPARATION
	difficulty_label.text = "난이도 %d / 100" % difficulty

	for index in room_size_buttons.size():
		var size_data: Dictionary = ROOM_SIZES[int(rooms[index]["size"])]
		room_size_buttons[index].text = "%s (%d명)" % [size_data["name"], size_data["capacity"]] if bool(rooms[index]["enabled"]) else "일반 통로"
		room_size_buttons[index].disabled = phase != Phase.PREPARATION
		var trap: Dictionary = TRAPS[int(rooms[index]["trap"])]
		trap_buttons[index].text = trap["name"]
		trap_buttons[index].disabled = phase != Phase.PREPARATION or not bool(rooms[index]["enabled"])

	if phase == Phase.PREPARATION:
		hint_label.text = "교차 지점을 통로 또는 방으로 설정하세요. 유닛을 누른 뒤 방을 누르면 무료로 초기 배치합니다."
	elif phase == Phase.BATTLE:
		hint_label.text = "재배치 포인트는 몬스터 즉시 이동 전용입니다. 유닛 → 목적지 방 선택 · 웨이브마다 3 회복"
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
		if int(defenders[index]["room"]) == room_index and bool(defenders[index]["alive"]):
			result.append(index)
	return result


func has_enemy_in_room(room_index: int) -> bool:
	for enemy in enemies:
		if int(enemy["room"]) == room_index:
			return true
	return false


func map_point(view: Control, node_index: int) -> Vector2:
	var normalized: Vector2 = MAP_NODES[node_index]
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
	view.draw_string(font, Vector2(28, 42), "적은 항상 입구에서 출발해 예고된 상단·하단 길을 따라 둥지로 이동합니다.", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)

	for edge in MAP_EDGES:
		var from_position := map_point(view, edge.x)
		var to_position := map_point(view, edge.y)
		view.draw_line(from_position, to_position, Color("#302b2a"), 18, true)
		view.draw_line(from_position, to_position, Color("#766452"), 5, true)

	draw_selected_sight(view, font)

	var entrance := map_point(view, 0)
	var nest := map_point(view, 5)
	view.draw_circle(entrance, 31, Color("#421f2a"))
	view.draw_arc(entrance, 31, 0, TAU, 32, DANGER, 3)
	view.draw_string(font, entrance + Vector2(-30, -42), "입구", HORIZONTAL_ALIGNMENT_CENTER, 60, 17, DANGER)
	view.draw_circle(nest, 39, Color("#4b2830"))
	view.draw_arc(nest, 39, 0, TAU, 32, GOLD, 3)
	view.draw_string(font, nest + Vector2(-34, 6), "둥지", HORIZONTAL_ALIGNMENT_CENTER, 68, 17, GOLD)

	defender_hitboxes.clear()
	room_hitboxes.clear()
	for room_index in rooms.size():
		var center := map_point(view, int(rooms[room_index]["node"]))
		var radius := room_radius(room_index)
		room_hitboxes[room_index] = Rect2(center - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0))
		if not bool(rooms[room_index]["enabled"]):
			view.draw_circle(center, radius, Color("#181d28"))
			view.draw_arc(center, radius, 0, TAU, 24, Color("#586174"), 2)
			view.draw_string(font, center + Vector2(-55, -40), "%s · 통로" % rooms[room_index]["name"], HORIZONTAL_ALIGNMENT_CENTER, 110, 15, MUTED)
			continue

		var size_data: Dictionary = ROOM_SIZES[int(rooms[room_index]["size"])]
		var tint: Color = [Color("#1b2734"), Color("#202a3b"), Color("#292b40")][int(rooms[room_index]["size"])]
		view.draw_circle(center, radius, tint)
		view.draw_arc(center, radius, 0, TAU, 48, Color("#63718d"), 3)
		view.draw_string(font, center + Vector2(-76, -radius - 10), "%s · %s · %d/%d" % [rooms[room_index]["name"], size_data["name"], defenders_in_room(room_index).size(), size_data["capacity"]], HORIZONTAL_ALIGNMENT_CENTER, 152, 15, INK)

		var trap: Dictionary = TRAPS[int(rooms[room_index]["trap"])]
		var trap_state := "대기"
		if float(rooms[room_index]["trap_active"]) > 0.0:
			trap_state = "발동 %.1fs" % float(rooms[room_index]["trap_active"])
		elif float(rooms[room_index]["trap_cooldown"]) > 0.0:
			trap_state = "쿨 %.1fs" % float(rooms[room_index]["trap_cooldown"])
		view.draw_circle(center + Vector2(-7, radius + 13), 6, trap["color"])
		view.draw_string(font, center + Vector2(4, radius + 18), "%s · %s" % [trap["name"], trap_state], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, trap["color"])

		var unit_indices := defenders_in_room(room_index)
		for local_index in unit_indices.size():
			var unit_index := unit_indices[local_index]
			var unit := defenders[unit_index]
			var position := defender_draw_position(center, room_index, local_index, unit_indices.size())
			var unit_radius := 19.0
			var unit_color: Color = ROLE_COLORS[unit["role"]]
			if float(unit["flash"]) > 0.0:
				unit_color = Color.WHITE
			if selected_defender == unit_index:
				view.draw_circle(position, unit_radius + 6, GOLD)
			view.draw_circle(position, unit_radius + 3, Color("#0d121a"))
			view.draw_circle(position, unit_radius, unit_color)
			var hp_ratio := clampf(float(unit["hp"]) / float(unit["max_hp"]), 0.0, 1.0)
			view.draw_rect(Rect2(position + Vector2(-21, 23), Vector2(42, 5)), Color("#3c1d26"), true)
			view.draw_rect(Rect2(position + Vector2(-21, 23), Vector2(42 * hp_ratio, 5)), Color("#61d18b"), true)
			view.draw_string(font, position + Vector2(-38, -27), "%s L%d" % [unit["name"], unit["level"]], HORIZONTAL_ALIGNMENT_CENTER, 76, 11, INK)
			view.draw_string(font, position + Vector2(-31, 4), String(unit["role"]), HORIZONTAL_ALIGNMENT_CENTER, 62, 10, Color("#10131a"))
			if float(unit["move_cd"]) > 0.0:
				view.draw_string(font, position + Vector2(-24, 40), "이동 %.1f" % float(unit["move_cd"]), HORIZONTAL_ALIGNMENT_CENTER, 48, 10, MUTED)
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
		view.draw_string(font, Vector2(view.size.x * 0.5 - 70, 52), "전투 일시정지", HORIZONTAL_ALIGNMENT_CENTER, 140, 18, GOLD)


func draw_selected_sight(view: Control, font: Font) -> void:
	if selected_defender < 0 or selected_defender >= defenders.size():
		return
	var unit := defenders[selected_defender]
	if not bool(unit["alive"]):
		return
	var attack_range := float(unit["range"])
	if unit["role"] == "궁수" and int(unit["level"]) >= 3:
		attack_range += 0.10
	var unit_node := int(rooms[int(unit["room"])]["node"])
	var center := map_point(view, unit_node)
	if attack_range <= 0.0:
		view.draw_string(font, center + Vector2(-60, -112), "회복 범위: 같은 방", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, ACCENT)
		return
	for edge in MAP_EDGES:
		var neighbor := -1
		if edge.x == unit_node:
			neighbor = edge.y
		elif edge.y == unit_node:
			neighbor = edge.x
		if neighbor < 0:
			continue
		var normalized_length: float = MAP_NODES[unit_node].distance_to(MAP_NODES[neighbor])
		var fraction: float = minf(1.0, attack_range / maxf(0.001, normalized_length))
		var endpoint: Vector2 = center.lerp(map_point(view, neighbor), fraction)
		view.draw_line(center, endpoint, Color(0.40, 0.94, 0.82, 0.34), 12, true)
		view.draw_line(center, endpoint, ACCENT, 2, true)
	view.draw_circle(center, 7, ACCENT)
	view.draw_string(font, center + Vector2(-70, -112), "%s 시야 · 사거리 %.2f" % [unit["role"], attack_range], HORIZONTAL_ALIGNMENT_CENTER, 140, 13, ACCENT)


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
			show_toast("%s 선택 — 이동할 방을 누르세요." % defenders[selected_defender]["name"])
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
	if not bool(unit["alive"]):
		return
	var old_room := int(unit["room"])
	if old_room == target_room:
		selected_defender = -1
		return
	if not bool(rooms[target_room]["enabled"]):
		show_toast("일반 통로에는 유닛을 배치할 수 없습니다.")
		return
	var capacity := int(ROOM_SIZES[int(rooms[target_room]["size"])]["capacity"])
	if defenders_in_room(target_room).size() >= capacity:
		show_toast("목적지 방이 가득 찼습니다.")
		return
	if phase == Phase.BATTLE:
		if float(unit["move_cd"]) > 0.0:
			show_toast("%s의 재배치 쿨타임이 %.1f초 남았습니다." % [unit["name"], unit["move_cd"]])
			return
		var cost := maxi(1, graph_distance(int(rooms[old_room]["node"]), int(rooms[target_room]["node"])))
		if command_points < cost:
			show_toast("재배치 포인트가 부족합니다. 필요 포인트: %d" % cost)
			return
		command_points -= cost
		moves_made += 1
		unit["move_cd"] = role_move_cooldown(String(unit["role"]))
	unit["room"] = target_room
	show_toast("%s → 방 %d 즉시 재배치" % [unit["name"], target_room + 1])
	selected_defender = -1


func role_move_cooldown(role: String) -> float:
	match role:
		"탱커": return 6.0
		"근접": return 4.0
		"궁수": return 3.0
		_: return 4.0
