extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player:
		player.velocity.y = -450
		current_cooldown = cooldown
