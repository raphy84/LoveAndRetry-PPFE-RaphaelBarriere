extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player:
		var dir = Vector2.RIGHT if not player.using_gamepad else player.joy_aim.normalized()
		if player.using_gamepad and dir != Vector2.ZERO:
			player.velocity = dir * 600
		else:
			var mouse_pos = player.get_global_mouse_position()
			var look_dir = player.global_position.direction_to(mouse_pos).normalized()
			player.velocity = Vector2(look_dir.x, 0).normalized() * 600
		current_cooldown = cooldown
