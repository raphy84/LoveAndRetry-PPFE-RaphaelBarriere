extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player:
		player.global_position.y -= 40
		player.velocity.y = -200
		current_cooldown = cooldown
