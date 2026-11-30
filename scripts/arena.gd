extends Node2D
class_name CombatArena

signal player_fire_requested(origin: Vector2, direction: Vector2)
signal hostile_fire_requested(origin: Vector2, direction: Vector2)
signal player_health_changed(current: int, maximum: int)
signal player_healed(amount: int)
signal player_destroyed
signal hostile_count_changed(remaining: int)
signal regular_hostiles_cleared
signal boss_destroyed

const HostileScene = preload("res://scenes/hostile_ship.tscn")
const AsteroidScene = preload("res://scenes/asteroid.tscn")
const DebrisScene = preload("res://scenes/debris.tscn")
const RepairKitScene = preload("res://scenes/repair_kit.tscn")
const BossScene = preload("res://scenes/boss_ship.tscn")
const ARENA_RECT := Rect2(48.0, 88.0, 1184.0, 588.0)
const PLAYER_START := Vector2(640.0, 570.0)

@onready var player: PlayerShip = $Player
var active_physics_contacts: Dictionary = {}
var level_plan: LevelPlan
var starting_health: int = PlayerShip.MAX_HEALTH
var remaining_hostiles: int = 0


func configure(plan: LevelPlan, player_health: int) -> void:
	level_plan = plan
	starting_health = clampi(player_health, 1, PlayerShip.MAX_HEALTH)


func _ready() -> void:
	process_physics_priority = 100
	player.global_position = PLAYER_START
	player.velocity = Vector2.ZERO
	player.health = starting_health
	player.health_changed.emit(player.health, PlayerShip.MAX_HEALTH)
	player.fire_requested.connect(_on_player_fire_requested)
	player.health_changed.connect(func(current: int, maximum: int) -> void: player_health_changed.emit(current, maximum))
	player.healed.connect(func(amount: int) -> void: player_healed.emit(amount))
	player.destroyed.connect(func() -> void: player_destroyed.emit())
	_spawn_level_plan()
	queue_redraw()


func _physics_process(delta: float) -> void:
	simulate_physics_step(delta)


func simulate_physics_step(delta: float) -> void:
	var bodies: Array[ArcadePhysicsBody] = []
	for entity in get_tree().get_nodes_in_group("physical_body"):
		if not is_ancestor_of(entity):
			continue
		if entity is Node and entity.has_method("get_physics_body"):
			var body: ArcadePhysicsBody = entity.call("get_physics_body")
			if body != null:
				bodies.append(body)
	ArcadePhysics.step(bodies, delta, ARENA_RECT, active_physics_contacts)


func _spawn_level_plan() -> void:
	if level_plan == null:
		return
	remaining_hostiles = int(level_plan.composition.get("enemy_ships", 0))
	if level_plan.is_boss_level():
		remaining_hostiles = 1
	for spawn in level_plan.spawns:
		var kind := int(spawn["kind"])
		match kind:
			LevelPlan.EntityKind.ENEMY:
				var hostile := HostileScene.instantiate() as HostileShip
				hostile.global_position = spawn["position"]
				hostile.set_target(player)
				hostile.fire_requested.connect(_on_hostile_fire_requested)
				hostile.destroyed.connect(_on_regular_hostile_destroyed)
				add_child(hostile)
			LevelPlan.EntityKind.ASTEROID:
				var asteroid := AsteroidScene.instantiate() as AsteroidHazard
				asteroid.position = spawn["position"]
				asteroid.drift_seed = int(spawn.get("drift_seed", level_plan.seed))
				add_child(asteroid)
			LevelPlan.EntityKind.DEBRIS:
				var debris := DebrisScene.instantiate() as MovingDebris
				debris.configure(spawn)
				add_child(debris)
			LevelPlan.EntityKind.REPAIR_KIT:
				var repair_kit := RepairKitScene.instantiate() as RepairKit
				repair_kit.configure(spawn)
				add_child(repair_kit)
			LevelPlan.EntityKind.BOSS:
				var boss := BossScene.instantiate() as BossShip
				boss.position = spawn["position"]
				boss.set_target(player)
				boss.fire_requested.connect(_on_hostile_fire_requested)
				boss.destroyed.connect(_on_boss_destroyed)
				add_child(boss)
	hostile_count_changed.emit(remaining_hostiles)


func _on_player_fire_requested(origin: Vector2, direction: Vector2) -> void:
	player_fire_requested.emit(origin, direction)


func _on_hostile_fire_requested(origin: Vector2, direction: Vector2) -> void:
	hostile_fire_requested.emit(origin, direction)


func _on_regular_hostile_destroyed() -> void:
	remaining_hostiles = maxi(0, remaining_hostiles - 1)
	hostile_count_changed.emit(remaining_hostiles)
	if remaining_hostiles == 0:
		regular_hostiles_cleared.emit()


func _on_boss_destroyed() -> void:
	remaining_hostiles = 0
	hostile_count_changed.emit(remaining_hostiles)
	boss_destroyed.emit()


func _draw() -> void:
	draw_rect(ARENA_RECT, Color(0.035, 0.065, 0.13, 0.72), true)
	var rng := RandomNumberGenerator.new()
	rng.seed = 72411
	for index in range(96):
		var star := Vector2(rng.randf_range(0.0, 1280.0), rng.randf_range(0.0, 720.0))
		var radius := rng.randf_range(0.7, 1.7)
		draw_circle(star, radius, Color(0.44, 0.65, 0.9, rng.randf_range(0.12, 0.48)))

	for x in range(ARENA_RECT.position.x + 48.0, ARENA_RECT.end.x, 64.0):
		draw_line(Vector2(x, ARENA_RECT.position.y), Vector2(x, ARENA_RECT.end.y), Color(0.19, 0.34, 0.52, 0.13), 1.0)
	for y in range(ARENA_RECT.position.y + 48.0, ARENA_RECT.end.y, 64.0):
		draw_line(Vector2(ARENA_RECT.position.x, y), Vector2(ARENA_RECT.end.x, y), Color(0.19, 0.34, 0.52, 0.13), 1.0)
	draw_rect(ARENA_RECT, Color(0.22, 0.73, 0.92, 0.8), false, 2.0)
	for corner in [ARENA_RECT.position, Vector2(ARENA_RECT.end.x, ARENA_RECT.position.y), ARENA_RECT.end, Vector2(ARENA_RECT.position.x, ARENA_RECT.end.y)]:
		draw_circle(corner, 4.0, Color(0.35, 0.9, 1.0))
