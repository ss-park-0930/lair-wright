class_name MonsterSquadBattleTest
extends Node2D

const RANDOM_SEED := 7319
const SPIDER_SCALE := 1.34
const GOBLIN_SCALE := 0.96
const BATTLE_RESTART_DELAY := 2.8

var _simulation: BattleSimulation
var _visual_states: Array[BattleUnitVisualState] = []
var _spider_renderer := ThornbackCrawlerBattleSpriteRenderer.new()
var _goblin_renderer := GoblinGuardDefeatSpriteRenderer.new()
var _restart_remaining := 0.0
var _completed_battle_count := 0


func _ready() -> void:
	_simulation = BattleSimulation.new(DamageResolver.new(
		CriticalResolver.new(SeededRandomSource.new(RANDOM_SEED))
	))
	_simulation.unit_damaged.connect(_on_unit_damaged)
	_simulation.battle_finished.connect(_on_battle_finished)
	_start_battle()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	queue_redraw()


func _process(delta: float) -> void:
	if _simulation.is_finished():
		_restart_remaining = maxf(0.0, _restart_remaining - delta)
		if _restart_remaining <= 0.0:
			_start_battle()
	else:
		_simulation.advance(delta)
	for combatant in _simulation.get_combatants():
		var visual_state := _find_visual_state(
			combatant.get_unit().get_unit_id()
		)
		if visual_state != null:
			visual_state.advance(
				delta,
				combatant.get_unit().get_action().get_kind(),
				combatant.get_combat_profile().get_move_speed()
			)
	queue_redraw()


func _draw() -> void:
	_draw_room()
	var combatants := _simulation.get_combatants()
	combatants.sort_custom(_sort_combatants_by_y)
	for combatant in combatants:
		_draw_combatant(combatant)


func get_simulation() -> BattleSimulation:
	return _simulation


func get_completed_battle_count() -> int:
	return _completed_battle_count


func _start_battle() -> void:
	_simulation.setup(_create_battle_setup())
	_visual_states.clear()
	for combatant in _simulation.get_combatants():
		_visual_states.append(BattleUnitVisualState.new(
			combatant.get_unit().get_unit_id()
		))
	_restart_remaining = 0.0


func _create_battle_setup() -> BattleSetup:
	var center := get_viewport_rect().size * 0.5
	var spider_profile := BattleCombatProfile.new(
		170.0,
		148.0,
		0.72,
		0.52,
		12.0,
		0.48
	)
	var goblin_profile := BattleCombatProfile.new(
		125.0,
		160.0,
		0.82,
		0.50,
		10.0,
		0.64
	)
	var spiders: Array[BattleUnitSpawn] = []
	var goblins: Array[BattleUnitSpawn] = []
	for index in range(3):
		var formation_y := float(index - 1) * 106.0
		spiders.append(BattleUnitSpawn.new(
			index + 1,
			&"monster.common.thornback_crawler",
			48.0,
			0.0,
			center + Vector2(-285.0, formation_y + 22.0),
			spider_profile
		))
		goblins.append(BattleUnitSpawn.new(
			index + 101,
			&"unit.goblin_guard",
			72.0,
			12.0,
			center + Vector2(285.0, formation_y),
			goblin_profile
		))
	var squads: Array[BattleSquadSetup] = [
		BattleSquadSetup.new(
			&"spider_squad",
			UnitFaction.Type.INVADER,
			spiders
		),
		BattleSquadSetup.new(
			&"goblin_squad",
			UnitFaction.Type.DEFENDER,
			goblins
		),
	]
	return BattleSetup.new(
		&"test.monster_squad_room",
		RANDOM_SEED,
		squads
	)


func _draw_combatant(combatant: BattleCombatantState) -> void:
	var unit := combatant.get_unit()
	var visual_state := _find_visual_state(unit.get_unit_id())
	if visual_state == null:
		return
	var position := unit.get_location().get_map_position()
	var defeated := not unit.is_active()
	var shadow_size := Vector2(54.0, 15.0) if defeated \
		else Vector2(64.0, 18.0)
	_draw_unit_shadow(position, shadow_size)
	if unit.get_definition_id() == &"monster.common.thornback_crawler":
		_spider_renderer.draw(
			self,
			position,
			unit.get_unit_id(),
			unit.get_action().get_kind(),
			unit.get_action().get_progress(),
			visual_state.get_defeat_elapsed()
				/ ThornbackCrawlerBattleSpriteRenderer.DEFEATED_ANIMATION_DURATION,
			_simulation.get_elapsed_time(),
			combatant.get_facing_direction(),
			SPIDER_SCALE
		)
	else:
		var action_progress := unit.get_action().get_progress()
		if unit.get_action().get_kind() == UnitActionKind.Type.DEFEATED:
			action_progress = visual_state.get_defeat_elapsed() \
				/ GoblinGuardDefeatSpriteRenderer.DEFEATED_ANIMATION_DURATION
		_goblin_renderer.draw(
			self,
			position,
			unit.get_unit_id(),
			unit.get_action().get_kind(),
			action_progress,
			visual_state.get_movement_cycle(),
			_simulation.get_elapsed_time(),
			combatant.get_facing_direction(),
			GOBLIN_SCALE,
			visual_state.get_hit_progress()
		)
	if visual_state.get_hit_progress() > 0.0 \
			and unit.get_definition_id() \
				== &"monster.common.thornback_crawler":
		_draw_hit_burst(
			position,
			-combatant.get_facing_direction(),
			visual_state.get_hit_progress()
		)
	_draw_health_bar(
		position + Vector2(-48.0, 22.0),
		unit,
		combatant.get_squad_id()
	)


func _draw_room() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color("#070c0b"), true)
	var room_rect := Rect2(
		Vector2(72.0, 58.0),
		viewport_size - Vector2(144.0, 116.0)
	)
	draw_rect(room_rect, Color("#111b17"), true)
	draw_rect(room_rect, Color("#314037"), false, 7.0)
	for y in range(int(room_rect.position.y + 50.0), int(room_rect.end.y), 52):
		draw_line(
			Vector2(room_rect.position.x, float(y)),
			Vector2(room_rect.end.x, float(y)),
			Color(0.20, 0.28, 0.24, 0.20),
			2.0
		)
	var center := viewport_size * 0.5
	draw_line(
		Vector2(center.x, room_rect.position.y + 16.0),
		Vector2(center.x, room_rect.end.y - 16.0),
		Color(0.46, 0.18, 0.14, 0.22),
		3.0
	)


func _draw_unit_shadow(position: Vector2, size: Vector2) -> void:
	draw_set_transform(position + Vector2(0.0, 5.0), 0.0, size)
	draw_circle(Vector2.ZERO, 1.0, Color(0.0, 0.0, 0.0, 0.40))
	draw_set_transform(Vector2.ZERO)


func _draw_health_bar(
	position: Vector2,
	unit: BattleUnitState,
	squad_id: StringName
) -> void:
	var health := unit.get_health()
	var total_capacity := health.get_maximum_health() + health.get_shield()
	var total_remaining := health.get_current_health() + health.get_shield()
	var ratio := clampf(total_remaining / maxf(1.0, total_capacity), 0.0, 1.0)
	var color := Color("#d9534f") if squad_id == &"spider_squad" \
		else Color("#68b45d")
	var rect := Rect2(position, Vector2(96.0, 6.0))
	draw_rect(rect.grow(2.0), Color("#050706"), true)
	draw_rect(rect, Color("#26302b"), true)
	draw_rect(
		Rect2(rect.position, Vector2(rect.size.x * ratio, rect.size.y)),
		color,
		true
	)


func _draw_hit_burst(
	position: Vector2,
	impact_direction: Vector2,
	strength: float
) -> void:
	var center := position + impact_direction.normalized() * 28.0 - Vector2(0.0, 42.0)
	for index in range(5):
		var direction := impact_direction.normalized().rotated(
			lerpf(-0.8, 0.8, float(index) / 4.0)
		)
		draw_line(
			center,
			center + direction * (8.0 + float(index % 2) * 4.0) * strength,
			Color(1.0, 0.70, 0.24, 0.92 * strength),
			2.0,
			true
		)


func _find_visual_state(unit_id: int) -> BattleUnitVisualState:
	for visual_state in _visual_states:
		if visual_state.get_unit_id() == unit_id:
			return visual_state
	return null


func _sort_combatants_by_y(
	left: BattleCombatantState,
	right: BattleCombatantState
) -> bool:
	return left.get_unit().get_location().get_map_position().y \
		< right.get_unit().get_location().get_map_position().y


func _on_unit_damaged(event: UnitDamagedEvent) -> void:
	var visual_state := _find_visual_state(event.get_target_unit_id())
	if visual_state != null:
		visual_state.register_hit()


func _on_battle_finished(_winning_squad_id: StringName) -> void:
	_completed_battle_count += 1
	_restart_remaining = BATTLE_RESTART_DELAY


func _on_viewport_size_changed() -> void:
	# Resizing only redraws the room and never resets authoritative combat state.
	queue_redraw()


