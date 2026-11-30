extends SceneTree

const MainScene = preload("res://scenes/main.tscn")

var failures: int = 0
var game: Node


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	game = MainScene.instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	for regular_count in [4, 5, 6]:
		await _test_full_route(9100 + regular_count, regular_count)
	if failures == 0:
		print("Run-progression tests passed.")
	else:
		printerr("Run-progression tests failed with %d failure(s)." % failures)
	quit(1 if failures > 0 else 0)


func _test_full_route(seed_value: int, regular_count: int) -> void:
	_check(game.start_new_run(seed_value, regular_count), "new seeded run starts successfully")
	await process_frame
	_check(game.run_plan.regular_level_count == regular_count, "run has the requested number of regular levels")
	_check(game.current_level_index == 0, "run starts at the first level")
	var expected_health := PlayerShip.MAX_HEALTH
	for level_index in range(regular_count):
		_check(game.current_level_index == level_index, "run visits regular levels in order")
		_check(not game.run_plan.levels[level_index].is_boss_level(), "regular route entries are not boss levels")
		var player: PlayerShip = game.arena.player
		if level_index == 0:
			player.damage_cooldown = 0.0
			player.take_damage(1)
		var health_to_preserve: int = player.health
		expected_health = health_to_preserve
		var hostiles := _hostiles_in_arena(game.arena)
		_check(not hostiles.is_empty(), "regular level has at least one hostile")
		for hostile in hostiles:
			hostile.take_damage(999)
		for frame in range(3):
			await process_frame
		_check(game.phase == "active", "clearing a regular level keeps the run active")
		_check(game.current_level_index == level_index + 1, "clearing hostiles advances exactly one level")
		_check(game.arena.player.health == expected_health, "health carries into the next level")

	var boss_level: LevelPlan = game.run_plan.levels[regular_count]
	_check(boss_level.is_boss_level(), "boss is the final route entry")
	_check(game.current_level_index == regular_count, "route enters the final boss level")
	var bosses: Array[Node] = game.arena.find_children("*", "BossShip", true, false)
	_check(bosses.size() == 1, "boss level instantiates one boss")
	if bosses.size() == 1:
		var capture_path := OS.get_environment("SPACE_FIGHTER_BOSS_CAPTURE")
		if not capture_path.is_empty() and DisplayServer.get_name() != "headless":
			await process_frame
			var boss_frame := game.get_viewport().get_texture().get_image()
			_check(boss_frame.save_png(capture_path) == OK, "boss encounter frame can be captured for visual review")
		(bosses[0] as BossShip).take_damage(999)
	await process_frame
	_check(game.phase == "complete", "defeating the boss completes the run")
	_check(game.hud.outcome_overlay.visible, "run victory is presented")


func _hostiles_in_arena(arena: CombatArena) -> Array[HostileShip]:
	var hostiles: Array[HostileShip] = []
	for child in arena.get_children():
		if child is HostileShip:
			hostiles.append(child as HostileShip)
	return hostiles


func _check(condition: bool, description: String) -> void:
	if condition:
		return
	failures += 1
	printerr("FAIL: %s" % description)
