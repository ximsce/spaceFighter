extends Area2D
class_name RepairKit

const HEAL_AMOUNT: int = LevelConfig.REPAIR_KIT_HEAL_AMOUNT

var is_collected: bool = false
var pulse_time: float = 0.0


func _ready() -> void:
	collision_layer = 64
	collision_mask = 1
	area_entered.connect(_on_area_entered)
	add_to_group("repair_kit")


func _process(delta: float) -> void:
	pulse_time += delta
	queue_redraw()


func configure(spawn: Dictionary) -> void:
	global_position = spawn.get("position", Vector2.ZERO)


func _on_area_entered(area: Area2D) -> void:
	if is_collected or not area is PlayerShip:
		return
	var player := area as PlayerShip
	player.heal(HEAL_AMOUNT)
	is_collected = true
	queue_free()


func _draw() -> void:
	var pulse := 1.0 + sin(pulse_time * 4.0) * 0.08
	draw_circle(Vector2.ZERO, 13.0 * pulse, Color(0.20, 0.95, 0.64, 0.28))
	draw_arc(Vector2.ZERO, 13.0 * pulse, 0.0, TAU, 32, Color(0.46, 1.0, 0.76), 2.0, true)
	draw_rect(Rect2(-3.0, -8.0, 6.0, 16.0), Color(0.75, 1.0, 0.83), true)
	draw_rect(Rect2(-8.0, -3.0, 16.0, 6.0), Color(0.75, 1.0, 0.83), true)
