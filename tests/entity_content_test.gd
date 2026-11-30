extends SceneTree

const PlayerScene = preload("res://scenes/player.tscn")
const ProjectileScene = preload("res://scenes/projectile.tscn")
const DebrisScene = preload("res://scenes/debris.tscn")
const RepairKitScene = preload("res://scenes/repair_kit.tscn")
const BossScene = preload("res://scenes/boss_ship.tscn")
const ARENA_BOUNDS := Rect2(48.0, 88.0, 1184.0, 588.0)

var failures: int = 0
var test_container: Node2D


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	test_container = Node2D.new()
	root.add_child(test_container)
	current_scene = test_container
	await _test_debris_behavior()
	await _test_repair_kit_behavior()
	await _test_boss_behavior()
	if failures == 0:
		print("Entity-content tests passed.")
	else:
		printerr("Entity-content tests failed with %d failure(s)." % failures)
	quit(1 if failures > 0 else 0)


func _test_debris_behavior() -> void:
	var player := PlayerScene.instantiate() as PlayerShip
	player.global_position = Vector2(400.0, 400.0)
	test_container.add_child(player)
	var debris := DebrisScene.instantiate() as MovingDebris
	debris.configure({
		"position": Vector2(438.0, 400.0),
		"orbit_center": Vector2(438.0, 400.0),
		"orbit_radius": 62.0,
		"orbit_speed": 0.8,
		"orbit_phase": 0.0,
		"health": 2,
	})
	test_container.add_child(debris)
	await process_frame
	_check(absf(debris.physics_body.movement_target.length()) > 1.0, "debris computes a nonzero pattern-driven movement target")
	var player_health_before: int = player.health
	var debris_health_before: int = debris.health
	player.damage_cooldown = 0.0
	player.velocity = Vector2(180.0, 0.0)
	debris.physics_body.velocity = Vector2(-10.0, 0.0)
	ArcadePhysics.step([player.physics_body, debris.physics_body], 0.0, ARENA_BOUNDS, {})
	_check(player.health < player_health_before, "hard debris collision damages the player")
	_check(debris.health < debris_health_before, "hard debris collision applies impact damage to debris")
	player.queue_free()
	debris.queue_free()
	await process_frame

	var target_debris := DebrisScene.instantiate() as MovingDebris
	target_debris.configure({
		"position": Vector2(560.0, 320.0),
		"orbit_center": Vector2(560.0, 320.0),
		"orbit_radius": 0.0,
		"health": 1,
	})
	test_container.add_child(target_debris)
	var projectile := ProjectileScene.instantiate() as CombatProjectile
	projectile.configure(Vector2(560.0, 320.0), Vector2.RIGHT, false)
	test_container.add_child(projectile)
	for frame in range(4):
		await physics_frame
	_check(not is_instance_valid(target_debris) or target_debris.is_queued_for_deletion(), "player projectile destroys debris through its collision mask")


func _test_repair_kit_behavior() -> void:
	var player := PlayerScene.instantiate() as PlayerShip
	player.global_position = Vector2(640.0, 380.0)
	test_container.add_child(player)
	await process_frame
	player.health = 3
	var kit := RepairKitScene.instantiate() as RepairKit
	kit.configure({"position": player.global_position})
	test_container.add_child(kit)
	for frame in range(4):
		await physics_frame
	_check(player.health == 3 + RepairKit.HEAL_AMOUNT, "repair kit restores configured health on player contact")
	_check(not is_instance_valid(kit) or kit.is_queued_for_deletion(), "repair kit is consumed after contact")
	player.health = PlayerShip.MAX_HEALTH - 1
	var restored := player.heal(RepairKit.HEAL_AMOUNT)
	_check(player.health == PlayerShip.MAX_HEALTH and restored == 1, "healing clamps to maximum health")
	player.queue_free()
	await process_frame


func _test_boss_behavior() -> void:
	var player := PlayerScene.instantiate() as PlayerShip
	player.global_position = Vector2(640.0, 570.0)
	test_container.add_child(player)
	var boss := BossScene.instantiate() as BossShip
	boss.global_position = Vector2(640.0, 200.0)
	test_container.add_child(boss)
	await process_frame
	boss.set_target(player)
	_check(boss.health > HostileShip.MAX_HEALTH, "boss has greater durability than a regular hostile")
	var fired := [false]
	boss.fire_requested.connect(func(_origin: Vector2, _direction: Vector2) -> void: fired[0] = true)
	boss.attack_timer = 0.0
	for frame in range(2):
		await physics_frame
	_check(fired[0], "boss emits its single telegraphed attack")
	var was_destroyed := [false]
	boss.destroyed.connect(func() -> void: was_destroyed[0] = true)
	boss.take_damage(LevelConfig.BOSS_HEALTH)
	_check(was_destroyed[0], "boss emits defeated signal when its health is depleted")
	player.queue_free()
	await process_frame


func _check(condition: bool, description: String) -> void:
	if condition:
		return
	failures += 1
	printerr("FAIL: %s" % description)
