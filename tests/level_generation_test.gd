extends SceneTree

const ARENA_BOUNDS := Rect2(48.0, 88.0, 1184.0, 588.0)
const PLAYER_START := Vector2(640.0, 570.0)
const LevelGeneratorScript = preload("res://scripts/level_generator.gd")

var failures: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_route_lengths_and_schedules()
	_test_seed_reproducibility()
	_test_composition_and_placement()
	if failures == 0:
		print("Level-generation tests passed.")
	else:
		printerr("Level-generation tests failed with %d failure(s)." % failures)
	quit(1 if failures > 0 else 0)


func _test_route_lengths_and_schedules() -> void:
	var expected_schedules: Dictionary = {
		4: [LevelPlan.Tier.EASY, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.HARD, LevelPlan.Tier.HARD],
		5: [LevelPlan.Tier.EASY, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.HARD, LevelPlan.Tier.HARD],
		6: [LevelPlan.Tier.EASY, LevelPlan.Tier.EASY, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.MEDIUM, LevelPlan.Tier.HARD, LevelPlan.Tier.HARD],
	}
	for regular_count in [4, 5, 6]:
		var run := LevelGeneratorScript.generate_run(301 + regular_count, regular_count)
		_check(run.regular_level_count == regular_count, "route preserves its requested regular level count")
		_check(run.levels.size() == regular_count + 1, "route appends exactly one boss level")
		for index in range(regular_count):
			_check(run.levels[index].tier == expected_schedules[regular_count][index], "route uses its configured tier schedule")
		_check(run.levels.back().is_boss_level(), "final route entry is a boss level")
		_check(run.levels.back().tier == LevelPlan.Tier.BOSS, "final route entry uses boss tier")
	var first_random_run := LevelGeneratorScript.generate_run(987654)
	var second_random_run := LevelGeneratorScript.generate_run(987654)
	_check(
		first_random_run.regular_level_count == second_random_run.regular_level_count,
		"random route length is reproducible from its run seed"
	)


func _test_seed_reproducibility() -> void:
	var first := LevelGeneratorScript.generate_run(712341, 6)
	var second := LevelGeneratorScript.generate_run(712341, 6)
	for index in range(first.levels.size()):
		_check(first.levels[index].seed == second.levels[index].seed, "level seeds reproduce from the run seed")
		var first_level: LevelPlan = first.levels[index]
		var second_level: LevelPlan = second.levels[index]
		var first_ok := LevelGeneratorScript.populate_level_plan(first_level, ARENA_BOUNDS, PLAYER_START)
		var second_ok := LevelGeneratorScript.populate_level_plan(second_level, ARENA_BOUNDS, PLAYER_START)
		_check(first_ok and second_ok, "seeded level plans can be populated")
		_check(first_level.composition == second_level.composition, "composition reproduces from the run seed")
		_check(first_level.spawns == second_level.spawns, "spawn parameters and positions reproduce from the run seed")


func _test_composition_and_placement() -> void:
	var generated_later_repair_kit := false
	for seed_value in range(64):
		var run := LevelGeneratorScript.generate_run(seed_value, 6)
		for level in run.levels:
			_check(
				LevelGeneratorScript.populate_level_plan(level, ARENA_BOUNDS, PLAYER_START),
				"generated level fits inside its configured entity cap"
			)
			_check(level.spawns.size() <= LevelConfig.MAX_GENERATED_ENTITIES_PER_LEVEL, "generated entity count respects its cap")
			if level.is_boss_level():
				_check(level.composition.get("boss", 0) == 1, "boss level contains one boss")
			else:
				_check(level.composition.get("enemy_ships", 0) >= 1, "regular level contains a hostile ship")
				_check(level.composition.get("repair_kits", 0) == (1 if level.has_repair_kit else 0), "repair kit count matches plan")
				if level.level_index == 0:
					_check(not level.has_repair_kit, "first level excludes repair kits")
				elif level.has_repair_kit:
					generated_later_repair_kit = true
			for index in range(level.spawns.size()):
				var spawn: Dictionary = level.spawns[index]
				var position: Vector2 = spawn["position"]
				var radius: float = spawn["radius"]
				_check(ARENA_BOUNDS.grow(-radius).has_point(position), "spawn remains within arena bounds")
				_check(position.distance_to(PLAYER_START) >= 112.0, "initial spawn keeps the player start clear")
				for other_index in range(index + 1, level.spawns.size()):
					var other: Dictionary = level.spawns[other_index]
					var separation: float = radius + float(other["radius"])
					_check(position.distance_to(other["position"]) >= separation, "initial spawns do not overlap")
	_check(generated_later_repair_kit, "repair kits can appear randomly after the first level")


func _check(condition: bool, description: String) -> void:
	if condition:
		return
	failures += 1
	printerr("FAIL: %s" % description)
