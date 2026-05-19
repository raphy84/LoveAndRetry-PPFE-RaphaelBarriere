extends Projectile

@export_category("References")
@export var Self : Node2D
@export var resource: Resource

@export_category("Statistics")
@export var damage: float = 20.0
@export var knock_back: float = 200

@export_category("Physics")
@export var forward_speed: float = 300.0
@export var lateral_speed: float = 5.0
@export var lateral_amount: float = 20.0
@export var lifetime: float = 3.0

var time_passed: float = 0.0
var direction: Vector2 = Vector2.RIGHT  # Direction calculée au spawn

func set_target(target: Node2D) -> void:
	# Calcule la direction une seule fois au moment du spawn
	var aim_offset = Vector2(0, 10 if target.global_position.x < Self.global_position.x else -10)
	direction = (target.global_position + aim_offset - Self.global_position).normalized()
	#await get_tree().create_timer(0.2).timeout
	#Self.set_collision_layer_value(11, true)
	#Self.set_collision_mask_value(11, true)

func _process(delta: float) -> void:
	time_passed += delta

	# Perpendiculaire à la direction pour l'ondulation latérale
	var right = Vector2(-direction.y, direction.x)

	var forward_move = direction * forward_speed * delta
	var lateral_offset = sin(time_passed * lateral_speed) * lateral_amount
	var lateral_move = right * lateral_offset * delta

	Self.global_position += forward_move + lateral_move
	
	if time_passed >= lifetime:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	for child in body.get_children():
		if child.has_method("take_damage"):
			var final_damage: float = ceil(damage * (1 + resource.charisma * 0.01))
			child.take_damage(final_damage, knock_back, Self.global_position, false)
	queue_free()
