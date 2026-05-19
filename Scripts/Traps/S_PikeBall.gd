extends Area2D

@export var damage : int = 10
@export var knock_back : int = 200

func _on_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage, knock_back, global_position)
		return
	
	for child in body.get_children():
		if child.has_method("take_damage"):
			child.take_damage(damage, knock_back, global_position, false)
			return
