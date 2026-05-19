extends Item
func activate_item() -> void:
	if current_cooldown > 0 or is_effect_active: return
	if player and player.health_sytem:
		is_effect_active = true
		for i in range(10):
			await player.get_tree().create_timer(1.0).timeout
			if is_instance_valid(player) and player.health_sytem:
				player.health_sytem.take_health(1, false)
		is_effect_active = false
		current_cooldown = cooldown
