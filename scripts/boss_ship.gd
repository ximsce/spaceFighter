extends Area2D
class_name BossShip

signal destroyed
signal fire_requested(origin: Vector2, direction: Vector2)

const ImpactEffect = preload("res://scripts/impact_effect.gd")
const PHYSICS_MASS: float = 6.5
const PHYSICS_RADIUS: float = 42.0
const PHYSICS_MAX_SPEED: float = 240.0
const PHYSICS_RESTITUTION: float = 0.22
const MOVEMENT_AMPLITUDE: float = 70.0
const MOVEMENT_FREQUENCY: float = 0.62

var health: int = LevelConfig.BOSS_HEALTH
var physics_body: ArcadePhysicsBody
var target: Area2D
var elapsed: float = 0.0
var attack_timer: float = 1.05
var hit_flash: float = 0.0
var telegraphing: bool = false
var is_destroyed: bool = false


func _ready() -> void:
	physics_body = ArcadePhysicsBody.new(
		self,
		PHYSICS_MASS,
		PHYSICS_RADIUS,
		PHYSICS_MAX_SPEED,
		PHYSICS_RESTITUTION
	)
	add_to_group("physical_body")
	collision_layer = 8
	collision_mask = 1 | 2
	add_to_group("boss_ship")


func set_target(player: Area2D) -> void:
	target = player


func _physics_process(delta: float) -> void:
	if is_destroyed:
		return
	elapsed += delta
	hit_flash = maxf(0.0, hit_flash - delta)
	physics_body.movement_target = Vector2(
		cos(elapsed * MOVEMENT_FREQUENCY) * MOVEMENT_AMPLITUDE * MOVEMENT_FREQUENCY,
		0.0
	)
	attack_timer -= delta
	telegraphing = attack_timer <= LevelConfig.BOSS_TELEGRAPH_TIME
	if attack_timer <= 0.0 and is_instance_valid(target):
		var direction := (target.global_position - global_position).normalized()
		fire_requested.emit(global_position + direction * 44.0, direction)
		attack_timer = LevelConfig.BOSS_ATTACK_INTERVAL
		telegraphing = false
	queue_redraw()


func take_damage(amount: int) -> void:
	if is_destroyed:
		return
	health = maxi(0, health - amount)
	hit_flash = 0.18
	var effect := ImpactEffect.new()
	effect.configure(global_position, Color(1.0, 0.36, 0.36), 0.8)
	get_tree().current_scene.add_child(effect)
	if health <= 0:
		is_destroyed = true
		physics_body.enabled = false
		destroyed.emit()
		var burst := ImpactEffect.new()
		burst.configure(global_position, Color(1.0, 0.32, 0.26), 2.2)
		get_tree().current_scene.add_child(burst)
		queue_free()


func get_physics_body() -> ArcadePhysicsBody:
	return physics_body


func take_impact_damage(amount: int) -> void:
	take_damage(amount)


func _draw() -> void:
	if telegraphing and is_instance_valid(target):
		draw_line(to_local(target.global_position), Vector2.ZERO, Color(1.0, 0.26, 0.24, 0.58), 2.5, true)
		draw_arc(Vector2.ZERO, 60.0, 0.0, TAU, 48, Color(1.0, 0.38, 0.3, 0.66), 3.0, true)
	var hull := Color(0.78, 0.16, 0.32)
	if hit_flash > 0.0 and int(hit_flash * 35.0) % 2 == 0:
		hull = Color.WHITE
	draw_colored_polygon(PackedVector2Array([
		Vector2(0.0, 42.0), Vector2(38.0, 12.0), Vector2(31.0, -25.0),
		Vector2(12.0, -16.0), Vector2(0.0, -34.0), Vector2(-12.0, -16.0),
		Vector2(-31.0, -25.0), Vector2(-38.0, 12.0)
	]), hull)
	draw_polyline(PackedVector2Array([
		Vector2(0.0, 42.0), Vector2(38.0, 12.0), Vector2(31.0, -25.0),
		Vector2(12.0, -16.0), Vector2(0.0, -34.0), Vector2(-12.0, -16.0),
		Vector2(-31.0, -25.0), Vector2(-38.0, 12.0), Vector2(0.0, 42.0)
	]), Color(1.0, 0.78, 0.78), 2.5, true)
	draw_circle(Vector2.ZERO, 10.0, Color(1.0, 0.68, 0.24))
	draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.95, 0.72))
