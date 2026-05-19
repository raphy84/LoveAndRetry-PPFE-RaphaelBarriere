extends Item
func activate_item() -> void:
	if current_cooldown > 0 or is_effect_active: return
	if player and player.health_sytem:
		is_effect_active = true
		player.health_sytem.invincible = true
		await player.get_tree().create_timer(2.0).timeout
		if is_instance_valid(player) and player.health_sytem:
			player.health_sytem.invincible = false
		is_effect_active = false
		current_cooldown = cooldown
