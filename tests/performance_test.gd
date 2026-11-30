extends SceneTree

const ArenaScene = preload("res://scenes/arena.tscn")
const ProjectileScene = preload("res://scenes/projectile.tscn")
const SAMPLE_FRAMES: int = 180

var failures: int = 0
var arena: CombatArena


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var hard_level := LevelPlan.new()
	hard_level.level_index = 4
	hard_level.tier = LevelPlan.Tier.HARD
	hard_level.kind = LevelPlan.Kind.COMBAT
	var max_composition_found := false
	for seed_value in range(1, 2049):
		hard_level.seed = seed_value
		if not LevelGenerator.populate_level_plan(
			hard_level,
			CombatArena.ARENA_RECT,
			CombatArena.PLAYER_START
		):
			continue
		var composition: Dictionary = hard_level.composition
		if (
			composition["enemy_ships"] == LevelConfig.TIER_PROFILES[LevelPlan.Tier.HARD]["enemy_ships"].y
			and composition["asteroids"] == LevelConfig.TIER_PROFILES[LevelPlan.Tier.HARD]["asteroids"].y
			and composition["debris"] == LevelConfig.TIER_PROFILES[LevelPlan.Tier.HARD]["debris"].y
		):
			max_composition_found = true
			break
	_check(max_composition_found, "maximum configured Hard composition can be generated")
	if not max_composition_found:
		quit(1)
		return

	arena = ArenaScene.instantiate() as CombatArena
	arena.configure(hard_level, PlayerShip.MAX_HEALTH)
	arena.hostile_fire_requested.connect(_on_hostile_fire_requested)
	root.add_child(arena)
	current_scene = arena
	await process_frame
	if DisplayServer.get_name() == "headless":
		print("Headless runtime detected; desktop frame-rate measurement skipped.")
		quit(0)
		return
	var start_time := Time.get_ticks_msec()
	for frame in range(SAMPLE_FRAMES):
		await process_frame
	var duration := maxi(1, Time.get_ticks_msec() - start_time)
	var measured_fps := int(float(SAMPLE_FRAMES) * 1000.0 / float(duration))
	print("Maximum-composition desktop average FPS: %d" % measured_fps)
	_check(measured_fps >= 30, "maximum configured composition sustains the 30 FPS floor")
	quit(1 if failures > 0 else 0)


func _on_hostile_fire_requested(origin: Vector2, direction: Vector2) -> void:
	var projectile := ProjectileScene.instantiate() as CombatProjectile
	projectile.configure(origin, direction, true)
	arena.add_child(projectile)


func _check(condition: bool, description: String) -> void:
	if condition:
		return
	failures += 1
	printerr("FAIL: %s" % description)
