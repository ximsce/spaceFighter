extends Node2D

const ArenaScene = preload("res://scenes/arena.tscn")
const ProjectileScene = preload("res://scenes/projectile.tscn")

var arena: CombatArena
var hud: PrototypeHUD
var phase: String = "active"
var remaining_enemies: int = 0
var run_plan: RunPlan
var run_seed: int = 0
var current_level_index: int = 0
var player_health: int = PlayerShip.MAX_HEALTH


func _ready() -> void:
	hud = PrototypeHUD.new()
	add_child(hud)
	hud.restart_requested.connect(_restart_run)
	start_new_run()


func _unhandled_input(event: InputEvent) -> void:
	if phase in ["complete", "defeated"] and event.is_action_pressed("restart_encounter"):
		_restart_run()


func start_new_run(seed_override: int = -1, regular_level_count: int = -1) -> bool:
	if seed_override < 0:
		var seed_rng := RandomNumberGenerator.new()
		seed_rng.randomize()
		run_seed = seed_rng.randi()
	else:
		run_seed = seed_override
	run_plan = LevelGenerator.generate_run(run_seed, regular_level_count)
	for level in run_plan.levels:
		if not LevelGenerator.populate_level_plan(level, CombatArena.ARENA_RECT, CombatArena.PLAYER_START):
			push_error("Unable to generate a valid level layout for seed %d." % run_seed)
			return false
	if is_instance_valid(arena):
		arena.queue_free()
	player_health = PlayerShip.MAX_HEALTH
	current_level_index = 0
	phase = "active"
	hud.outcome_overlay.visible = false
	_enter_current_level()
	return true


func _enter_current_level() -> void:
	if run_plan == null or current_level_index >= run_plan.levels.size():
		_finish_run(false)
		return
	phase = "active"
	var level: LevelPlan = run_plan.levels[current_level_index]
	arena = ArenaScene.instantiate() as CombatArena
	arena.configure(level, player_health)
	add_child(arena)
	arena.player_fire_requested.connect(_on_player_fire_requested)
	arena.hostile_fire_requested.connect(_on_hostile_fire_requested)
	arena.player_health_changed.connect(_on_player_health_changed)
	arena.player_healed.connect(_on_player_healed)
	arena.player_destroyed.connect(_on_player_destroyed)
	arena.hostile_count_changed.connect(_on_hostile_count_changed)
	arena.regular_hostiles_cleared.connect(_on_regular_hostiles_cleared)
	arena.boss_destroyed.connect(_on_boss_destroyed)
	remaining_enemies = arena.remaining_hostiles
	hud.set_health(arena.player.health, PlayerShip.MAX_HEALTH)
	hud.set_level_info(current_level_index + 1, run_plan.levels.size(), level.tier, level.is_boss_level())
	hud.set_remaining_enemies(remaining_enemies)


func _on_player_fire_requested(origin: Vector2, direction: Vector2) -> void:
	_spawn_projectile(origin, direction, false)


func _on_hostile_fire_requested(origin: Vector2, direction: Vector2) -> void:
	_spawn_projectile(origin, direction, true)


func _spawn_projectile(origin: Vector2, direction: Vector2, hostile_shot: bool) -> void:
	if phase != "active" or not is_instance_valid(arena):
		return
	var projectile: CombatProjectile = ProjectileScene.instantiate() as CombatProjectile
	projectile.configure(origin, direction, hostile_shot)
	arena.add_child(projectile)


func _on_player_health_changed(current: int, maximum: int) -> void:
	player_health = current
	hud.set_health(current, maximum)


func _on_player_healed(amount: int) -> void:
	hud.show_repair_kit(amount)


func _on_player_destroyed() -> void:
	_finish_run(false)


func _on_hostile_count_changed(remaining: int) -> void:
	remaining_enemies = remaining
	hud.set_remaining_enemies(remaining)


func _on_regular_hostiles_cleared() -> void:
	if phase != "active":
		return
	player_health = arena.player.health
	phase = "transition"
	arena.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	call_deferred("_advance_to_next_level")


func _advance_to_next_level() -> void:
	if phase != "transition":
		return
	if is_instance_valid(arena):
		arena.queue_free()
	current_level_index += 1
	_enter_current_level()


func _on_boss_destroyed() -> void:
	_finish_run(true)


func _finish_run(victory: bool) -> void:
	if phase != "active":
		return
	phase = "complete" if victory else "defeated"
	if is_instance_valid(arena):
		arena.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	hud.show_outcome(victory)


func _restart_run() -> void:
	if phase == "active" or phase == "transition":
		return
	start_new_run()
