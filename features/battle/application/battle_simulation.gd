class_name BattleSimulation
extends RefCounted

const ATTACK_RANGE_EPSILON := 0.05

signal unit_damaged(event: UnitDamagedEvent)
signal unit_defeated(unit_id: int, squad_id: StringName)
signal battle_finished(winning_squad_id: StringName)

var _damage_resolver: DamageResolver
var _targeting_policy := NearestEnemyTargetingPolicy.new()
var _setup: BattleSetup
var _combatants: Array[BattleCombatantState] = []
var _elapsed_time := 0.0
var _finished := false
var _winning_squad_id := &""


func _init(damage_resolver: DamageResolver) -> void:
	assert(damage_resolver != null, "battle damage resolver is required")
	_damage_resolver = damage_resolver


## Creates runtime units from the same typed setup used by game flow and tests.
func setup(battle_setup: BattleSetup) -> void:
	assert(battle_setup != null, "battle setup is required")
	_setup = battle_setup
	_combatants.clear()
	_elapsed_time = 0.0
	_finished = false
	_winning_squad_id = &""
	for squad in battle_setup.get_squads():
		for spawn in squad.get_members():
			var location := UnitLocationState.new()
			location.place_in_room(battle_setup.get_room_id(), spawn.get_position())
			var unit := BattleUnitState.new(
				spawn.get_unit_id(),
				spawn.get_definition_id(),
				squad.get_faction(),
				UnitHealthState.new(
					spawn.get_maximum_health(),
					-1.0,
					spawn.get_initial_shield()
				),
				location
			)
			unit.get_action().start(UnitActionKind.Type.MOVING, 0.0)
			_combatants.append(BattleCombatantState.new(
				unit,
				squad.get_squad_id(),
				spawn.get_combat_profile()
			))


## Advances authoritative movement, targeting, attacks, damage, and defeat state.
func advance(delta: float) -> void:
	assert(delta >= 0.0, "battle delta must not be negative")
	if _setup == null or _finished:
		return
	_elapsed_time += delta
	for combatant in _combatants:
		if combatant.get_unit().is_active():
			_advance_combatant(combatant, delta)
	_check_battle_finished()


func get_combatants() -> Array[BattleCombatantState]:
	var result: Array[BattleCombatantState] = []
	result.append_array(_combatants)
	return result


func get_combatant(unit_id: int) -> BattleCombatantState:
	for combatant in _combatants:
		if combatant.get_unit().get_unit_id() == unit_id:
			return combatant
	return null


func get_elapsed_time() -> float:
	return _elapsed_time


func is_finished() -> bool:
	return _finished


func get_winning_squad_id() -> StringName:
	return _winning_squad_id


func _advance_combatant(combatant: BattleCombatantState, delta: float) -> void:
	var action := combatant.get_unit().get_action()
	match action.get_kind():
		UnitActionKind.Type.ATTACKING:
			_advance_attack(combatant, delta)
		UnitActionKind.Type.IDLE:
			_advance_idle(combatant, delta)
		UnitActionKind.Type.MOVING:
			_advance_movement(combatant, delta)


func _advance_movement(combatant: BattleCombatantState, delta: float) -> void:
	var target := _targeting_policy.find_target(combatant, _combatants)
	if target == null:
		combatant.get_unit().get_action().return_to_idle()
		return
	var unit := combatant.get_unit()
	var offset := target.get_unit().get_location().get_map_position() \
		- unit.get_location().get_map_position()
	combatant.face(offset)
	var profile := combatant.get_combat_profile()
	if offset.length() <= profile.get_attack_range() + ATTACK_RANGE_EPSILON:
		_start_attack(combatant, target)
		return
	var travel_distance := minf(
		profile.get_move_speed() * delta,
		maxf(0.0, offset.length() - profile.get_attack_range())
	)
	unit.get_location().place_in_room(
		_setup.get_room_id(),
		unit.get_location().get_map_position()
			+ combatant.get_facing_direction() * travel_distance
	)


func _advance_attack(combatant: BattleCombatantState, delta: float) -> void:
	var action := combatant.get_unit().get_action()
	action.advance(delta)
	var profile := combatant.get_combat_profile()
	if not action.was_impact_resolved() \
			and action.get_progress() >= profile.get_impact_progress():
		_resolve_impact(combatant, action)
	if action.is_complete():
		action.return_to_idle()
		combatant.set_attack_cooldown(profile.get_attack_cooldown())


func _advance_idle(combatant: BattleCombatantState, delta: float) -> void:
	combatant.advance_attack_cooldown(delta)
	if combatant.get_attack_cooldown_remaining() > 0.0:
		return
	var target := _targeting_policy.find_target(combatant, _combatants)
	if target == null:
		return
	var distance := combatant.get_unit().get_location().get_map_position() \
		.distance_to(target.get_unit().get_location().get_map_position())
	if distance <= combatant.get_combat_profile().get_attack_range() \
			+ ATTACK_RANGE_EPSILON:
		_start_attack(combatant, target)
	else:
		combatant.get_unit().get_action().start(
			UnitActionKind.Type.MOVING,
			0.0,
			target.get_unit().get_unit_id()
		)


func _start_attack(
	combatant: BattleCombatantState,
	target: BattleCombatantState
) -> void:
	combatant.face(
		target.get_unit().get_location().get_map_position()
			- combatant.get_unit().get_location().get_map_position()
	)
	combatant.get_unit().get_action().start(
		UnitActionKind.Type.ATTACKING,
		combatant.get_combat_profile().get_attack_duration(),
		target.get_unit().get_unit_id()
	)


func _resolve_impact(
	attacker: BattleCombatantState,
	action: UnitActionState
) -> void:
	action.mark_impact_resolved()
	var target := get_combatant(action.get_target_unit_id())
	if target == null or not target.get_unit().is_active():
		return
	var damage_result := _damage_resolver.resolve(DamageRequest.new(
		attacker.get_combat_profile().get_base_damage(),
		1.0,
		false
	))
	var applied_damage := target.get_unit().apply_damage(
		damage_result.get_final_damage()
	)
	if applied_damage <= 0.0:
		return
	unit_damaged.emit(UnitDamagedEvent.new(
		attacker.get_unit().get_unit_id(),
		target.get_unit().get_unit_id(),
		applied_damage
	))
	if not target.get_unit().is_active():
		unit_defeated.emit(
			target.get_unit().get_unit_id(),
			target.get_squad_id()
		)


func _check_battle_finished() -> void:
	var active_squads: Array[StringName] = []
	for combatant in _combatants:
		if combatant.get_unit().is_active() \
				and not active_squads.has(combatant.get_squad_id()):
			active_squads.append(combatant.get_squad_id())
	if active_squads.size() > 1:
		return
	_finished = true
	_winning_squad_id = active_squads[0] if active_squads.size() == 1 else &""
	battle_finished.emit(_winning_squad_id)
