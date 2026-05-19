extends Item
func activate_item() -> void:
	if current_cooldown > 0 or is_effect_active: return
	if player and player.health_sytem:
		is_effect_active = true
		player.health_sytem.take_damage(8, 0, player.global_position, false, true)
		player.SPEED = player.SPEED * 2.0
		await player.get_tree().create_timer(5.0).timeout
		if is_instance_valid(player):
			player.SPEED = player.SPEED / 2.0
		is_effect_active = false
		current_cooldown = cooldown
