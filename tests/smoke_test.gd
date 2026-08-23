extends SceneTree


func _init() -> void:
	call_deferred("run_test")


func run_test() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var easy = packed.instantiate()
	root.add_child(easy)
	await process_frame
	easy.rng.seed = 20260819
	easy.set_difficulty(1)
	easy.start_battle()
	var easy_result := simulate_stage(easy, false)
	var easy_nest_hp: int = easy.nest_hp
	print("PROBE: difficulty1 no-action result=", easy_result, " time=", easy.stage_elapsed, " nest_hp=", easy.nest_hp, " enemies=", total_stage_enemies(easy))
	easy.queue_free()
	await process_frame

	var baseline = packed.instantiate()
	root.add_child(baseline)
	await process_frame
	baseline.rng.seed = 20260819
	baseline.start_battle()
	var baseline_result := simulate_stage(baseline, false)
	var baseline_nest_hp: int = baseline.nest_hp
	print("PROBE: no-action result=", baseline_result, " time=", baseline.stage_elapsed, " nest_hp=", baseline.nest_hp, " hero_lv=", baseline.hero_level, " mana=", baseline.mana)
	baseline.queue_free()
	await process_frame

	var game = packed.instantiate()
	root.add_child(game)
	await process_frame
	game.rng.seed = 20260819

	print("SMOKE: project loaded, phase=", game.phase)
	game.rooms[0]["trap"] = 1
	game.rooms[1]["trap"] = 2
	game.rooms[2]["trap"] = 3
	game.start_battle()
	probe_pause_and_sight(game)
	var first_result := simulate_stage(game, true)
	print("SMOKE: stage1 result=", first_result, " time=", game.stage_elapsed, " nest_hp=", game.nest_hp, " hero_lv=", game.hero_level, " monster_lv=", game.highest_defender_level(), " mana=", game.mana, " moves=", game.moves_made)

	var second_result := "not_run"
	if game.phase == game.Phase.CHECKPOINT:
		game.buy_checkpoint_option({"name_key": &"CHECKPOINT_DAMAGE_NAME", "description_key": &"CHECKPOINT_DAMAGE_DESC", "cost": 36, "id": "damage"})
		game.start_battle()
		second_result = simulate_stage(game, true)
		print("SMOKE: stage2 result=", second_result, " time=", game.stage_elapsed, " nest_hp=", game.nest_hp, " hero_lv=", game.hero_level, " monster_lv=", game.highest_defender_level(), " mana=", game.mana, " moves=", game.moves_made)

	var nightmare = packed.instantiate()
	root.add_child(nightmare)
	await process_frame
	nightmare.rng.seed = 20260819
	nightmare.set_difficulty(100)
	nightmare.rooms[0]["trap"] = 1
	nightmare.rooms[1]["trap"] = 2
	nightmare.rooms[2]["trap"] = 3
	nightmare.start_battle()
	var nightmare_result := simulate_stage(nightmare, true)
	print("PROBE: difficulty100 generic-build result=", nightmare_result, " time=", nightmare.stage_elapsed, " nest_hp=", nightmare.nest_hp, " enemies=", total_stage_enemies(nightmare))
	var monotonic_difficulty: bool = difficulty_curve_is_monotonic(nightmare)
	nightmare.queue_free()

	var balance_ok: bool = easy_result == "checkpoint" and easy_nest_hp > 0 and baseline_result == "defeat" and baseline_nest_hp <= 0 and first_result == "checkpoint" and second_result == "victory" and game.nest_hp > 0 and nightmare_result == "defeat" and monotonic_difficulty
	if not balance_ok:
		push_error("Difficulty regression: D1 should be forgiving, D35 should require active play, and a generic D100 build should fail.")
		quit(1)
	else:
		print("SMOKE_OK")
		quit(0)


func total_stage_enemies(game) -> int:
	var total := 0
	for wave in game.get_wave_plan():
		total += wave.size()
	return total


func difficulty_curve_is_monotonic(game) -> bool:
	var previous_count := -1
	var previous_hp := -1.0
	var previous_damage := -1.0
	var previous_spawn_window := INF
	for value in range(1, 101):
		game.difficulty = value
		var enemy_count := total_stage_enemies(game)
		var multipliers: DifficultyMultipliers = game.current_difficulty_multipliers()
		var hp_modifier: float = multipliers.get_enemy_health()
		var damage_modifier: float = multipliers.get_enemy_attack()
		var spawn_window: float = game.current_spawn_window()
		if enemy_count < previous_count or hp_modifier < previous_hp or damage_modifier < previous_damage or spawn_window > previous_spawn_window:
			push_error("Difficulty curve reversed at %d." % value)
			return false
		previous_count = enemy_count
		previous_hp = hp_modifier
		previous_damage = damage_modifier
		previous_spawn_window = spawn_window
	print("PROBE: difficulty curve 1..100 is monotonic")
	return true


func probe_pause_and_sight(game) -> void:
	game.pending_normal_choices = 1
	game.open_skill_choice()
	if not game.tactical_pause:
		push_error("Skill choice should pause by default.")
	game.set_skill_choice_pause(false)
	if game.tactical_pause:
		push_error("Skill choice pause toggle did not resume combat.")
	game.close_skill_overlay()
	game.pause_during_skill_choice = true

	game.wave_index = 0
	game.spawn_enemy("scout")
	var probe_enemy = game.enemies[0]
	var tank_node := int(game.rooms[game.defenders[0].room_index]["node"])
	var archer_node := int(game.rooms[game.defenders[3].room_index]["node"])
	if game.enemy_is_visible(tank_node, probe_enemy, game.defenders[0].get_definition().get_attack_range()):
		push_error("Melee unit saw an enemy at the distant entrance.")
	probe_enemy["segment_progress"] = 0.82
	if not game.enemy_is_visible(tank_node, probe_enemy, game.defenders[0].get_definition().get_attack_range()):
		push_error("Melee unit could not see an enemy near its room entrance.")
	probe_enemy["segment"] = 1
	probe_enemy["segment_progress"] = 0.5
	if not game.enemy_is_visible(archer_node, probe_enemy, game.defenders[3].get_definition().get_attack_range()):
		push_error("Archer could not see an enemy along its connected corridor.")
	game.enemies.clear()
	game.wave_index = -1
	game.spawn_route_cursor = 0
	game.wave_delay = 0.8
	print("PROBE: pause toggle and corridor line-of-sight OK")


func simulate_stage(game, use_actions: bool) -> String:
	var delta := 0.05
	for step in 9000:
		if game.phase != game.Phase.BATTLE:
			break

		if use_actions and step % 8 == 0:
			if game.enemies.size() >= 5 and game.roar_cooldown <= 0.0 and game.mana >= 10:
				game.use_roar()

			var danger_room := most_dangerous_room(game)
			if danger_room >= 0:
				move_unit_if_ready(game, 0, danger_room)
				if game.enemies.size() >= 4:
					move_unit_if_ready(game, 2, danger_room)

		if use_actions and step % 40 == 0 and game.pending_normal_choices + game.pending_special_choices > 0:
			var special: bool = game.pending_special_choices > 0
			game.open_skill_choice()
			var choices = game.get_skill_choices(5 if special else 3, special)
			if not choices.is_empty():
				game.select_skill(choices[0], special)

		game.update_battle(delta)

	match game.phase:
		game.Phase.CHECKPOINT: return "checkpoint"
		game.Phase.VICTORY: return "victory"
		game.Phase.DEFEAT: return "defeat"
		_: return "timeout"


func most_dangerous_room(game) -> int:
	if game.enemies.is_empty():
		return -1
	var result := -1
	var furthest := -1.0
	for enemy in game.enemies:
		var route_progress: float = game.enemy_route_progress(enemy)
		var target_room := int(enemy["room"])
		if target_room < 0:
			target_room = game.room_index_for_node(game.enemy_nearest_node(enemy))
		if target_room >= 0 and route_progress > furthest:
			furthest = route_progress
			result = target_room
	return result


func move_unit_if_ready(game, unit_index: int, target_room: int) -> void:
	if unit_index >= game.defenders.size():
		return
	var unit = game.defenders[unit_index]
	if not unit.is_alive() or unit.room_index == target_room or unit.reposition_cooldown > 0.0:
		return
	game.selected_defender = unit_index
	game.move_selected_defender(target_room)
