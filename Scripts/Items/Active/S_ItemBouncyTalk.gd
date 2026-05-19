extends Item

@export_group("Activation")
@export var propulsion_power : int = 500.0

func activate_item() -> void:
	if current_cooldown > 0:
		return
		
	if player:
		var dir = Vector2.ZERO
		
		# Si le joueur utilise une manette, on utilise la dernière direction du joystick
		if "using_gamepad" in player and player.using_gamepad and "joy_aim" in player:
			dir = player.joy_aim.normalized()
		else:
			# Sinon, on utilise la direction vers le curseur de la souris
			var mouse_pos = player.get_global_mouse_position()
			dir = player.global_position.direction_to(mouse_pos).normalized()
			
		# En cas de direction nulle (joystick au neutre), on propulse par défaut vers le haut
		if dir == Vector2.ZERO:
			dir = Vector2.UP
			
		player.velocity = dir * propulsion_power
		current_cooldown = cooldown
