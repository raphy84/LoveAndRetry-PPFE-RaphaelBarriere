extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player:
		var dir = Vector2.ZERO
		if "using_gamepad" in player and player.using_gamepad and "joy_aim" in player:
			dir = player.joy_aim.normalized()
		else:
			var mouse_pos = player.get_global_mouse_position()
			dir = player.global_position.direction_to(mouse_pos).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.UP
		player.velocity = dir * 350
		current_cooldown = cooldown
