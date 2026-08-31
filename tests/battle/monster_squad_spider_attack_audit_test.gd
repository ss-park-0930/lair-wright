extends SceneTree

const FIXED_DELTA := 1.0 / 60.0
const TEST_FRAME_COUNT := 300
const SPIDER_UNIT_IDS: Array[int] = [1, 2, 3]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var packed_scene: PackedScene = load(
		"res://scenes/monster_squad_battle_test.tscn"
	)
	var demo := packed_scene.instantiate() as MonsterSquadBattleTest
	root.add_child(demo)
	demo.set_process(false)
	var attack_frames: Array[int] = [0, 0, 0]
	var minimum_target_distances: Array[float] = [INF, INF, INF]
	for _frame in range(TEST_FRAME_COUNT):
		demo._process(FIXED_DELTA)
		for index in range(SPIDER_UNIT_IDS.size()):
			var spider := demo.get_simulation().get_combatant(
				SPIDER_UNIT_IDS[index]
			)
			var action := spider.get_unit().get_action()
			if action.get_kind() != UnitActionKind.Type.ATTACKING:
				continue
			attack_frames[index] += 1
			var target := demo.get_simulation().get_combatant(
				action.get_target_unit_id()
			)
			if target != null:
				minimum_target_distances[index] = minf(
					minimum_target_distances[index],
					spider.get_unit().get_location().get_map_position().distance_to(
						target.get_unit().get_location().get_map_position()
					)
				)
	for index in range(SPIDER_UNIT_IDS.size()):
		var spider := demo.get_simulation().get_combatant(SPIDER_UNIT_IDS[index])
		print(
			"SPIDER_ATTACK_AUDIT unit=%d frames=%d minimum_distance=%.2f final_action=%d"
			% [
				SPIDER_UNIT_IDS[index],
				attack_frames[index],
				minimum_target_distances[index],
				spider.get_unit().get_action().get_kind(),
			]
		)
		if attack_frames[index] <= 0:
			push_error("spider %d never entered attack animation" % SPIDER_UNIT_IDS[index])
			quit(1)
			return
	print("MONSTER_SQUAD_SPIDER_ATTACK_AUDIT_OK")
	quit()
