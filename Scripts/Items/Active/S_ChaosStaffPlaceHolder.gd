extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player:
		var angle = randf_range(-PI, PI)
		var dir = Vector2.RIGHT.rotated(angle)
		player.velocity = dir * 400
		current_cooldown = cooldown
