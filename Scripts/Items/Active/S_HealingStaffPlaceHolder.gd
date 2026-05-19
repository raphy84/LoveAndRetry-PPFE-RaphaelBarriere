extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player and player.health_sytem:
		player.health_sytem.take_health(20, false)
		current_cooldown = cooldown
