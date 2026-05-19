extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player and player.health_sytem:
		if randf() < 0.5:
			player.health_sytem.take_health(15, false)
		else:
			player.health_sytem.take_damage(5, 0, player.global_position, false, true)
		current_cooldown = cooldown
