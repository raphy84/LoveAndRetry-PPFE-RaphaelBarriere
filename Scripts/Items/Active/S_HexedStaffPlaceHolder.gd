extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player and player.health_sytem:
		# Dash forward
		var dir = Vector2.RIGHT if not player.using_gamepad else player.joy_aim.normalized()
		if not player.using_gamepad:
			var mouse_pos = player.get_global_mouse_position()
			dir = player.global_position.direction_to(mouse_pos).normalized()
		player.velocity = dir * 400
		player.health_sytem.take_damage(3, 0, player.global_position, false, true)
		current_cooldown = cooldown
