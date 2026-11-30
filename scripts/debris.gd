extends Area2D
class_name MovingDebris

signal destroyed

const ImpactEffect = preload("res://scripts/impact_effect.gd")
const PHYSICS_MASS: float = 1.5
const PHYSICS_RADIUS: float = 22.0
const PHYSICS_MAX_SPEED: float = 145.0
const PHYSICS_ACCELERATION: float = 620.0
const PHYSICS_RESTITUTION: float = 0.28

var health: int = LevelConfig.DEBRIS_HEALTH
var physics_body: ArcadePhysicsBody
var orbit_center: Vector2 = Vector2.ZERO
var orbit_radius: float = LevelConfig.DEBRIS_ORBIT_RADIUS_MIN
var orbit_speed: float = LevelConfig.DEBRIS_ORBIT_SPEED
var orbit_phase: float = 0.0
var elapsed: float = 0.0
var hit_flash: float = 0.0
var is_destroyed: bool = false


func configure(spawn: Dictionary) -> void:
	global_position = spawn.get("position", Vector2.ZERO)
	orbit_center = spawn.get("orbit_center", global_position)
	orbit_radius = float(spawn.get("orbit_radius", LevelConfig.DEBRIS_ORBIT_RADIUS_MIN))
	orbit_speed = float(spawn.get("orbit_speed", LevelConfig.DEBRIS_ORBIT_SPEED))
	orbit_phase = float(spawn.get("orbit_phase", 0.0))
	health = int(spawn.get("health", LevelConfig.DEBRIS_HEALTH))


func _ready() -> void:
	physics_body = ArcadePhysicsBody.new(
		self,
		PHYSICS_MASS,
		PHYSICS_RADIUS,
		PHYSICS_MAX_SPEED,
		PHYSICS_RESTITUTION,
		PHYSICS_ACCELERATION
	)
	add_to_group("physical_body")
	collision_layer = 32
	collision_mask = 2
	add_to_group("moving_debris")


func _physics_process(delta: float) -> void:
	if is_destroyed:
		return
	elapsed += delta
	hit_flash = maxf(0.0, hit_flash - delta)
	var radial := global_position - orbit_center
	if radial.length_squared() < 0.01:
		radial = Vector2.RIGHT.rotated(orbit_phase)
	radial = radial.normalized()
	var direction := 1.0 if orbit_speed >= 0.0 else -1.0
	var tangent := Vector2(-radial.y, radial.x) * direction
	physics_body.movement_target = tangent * absf(orbit_speed) * orbit_radius
	queue_redraw()


func take_damage(amount: int) -> void:
	if is_destroyed:
		return
	health = maxi(0, health - amount)
	hit_flash = 0.16
	var effect := ImpactEffect.new()
	effect.configure(global_position, Color(0.45, 0.86, 1.0), 0.55)
	get_tree().current_scene.add_child(effect)
	if health <= 0:
		is_destroyed = true
		physics_body.enabled = false
		destroyed.emit()
		var burst := ImpactEffect.new()
		burst.configure(global_position, Color(0.36, 0.8, 1.0), 1.2)
		get_tree().current_scene.add_child(burst)
		queue_free()


func get_physics_body() -> ArcadePhysicsBody:
	return physics_body


func take_impact_damage(amount: int) -> void:
	take_damage(amount)


func _draw() -> void:
	var body_color := Color(0.42, 0.58, 0.72)
	if hit_flash > 0.0:
		body_color = Color.WHITE
	draw_rect(Rect2(-10.0, -8.0, 20.0, 16.0), body_color, true)
	draw_rect(Rect2(-10.0, -8.0, 20.0, 16.0), Color(0.79, 0.94, 1.0), false, 2.0)
	draw_rect(Rect2(-29.0, -4.0, 15.0, 8.0), Color(0.22, 0.57, 0.85), true)
	draw_rect(Rect2(14.0, -4.0, 15.0, 8.0), Color(0.22, 0.57, 0.85), true)
	draw_line(Vector2(-22.0, 0.0), Vector2(22.0, 0.0), Color(0.66, 0.9, 1.0), 2.0, true)
	draw_circle(Vector2.ZERO, 5.0, Color(0.98, 0.68, 0.32))
