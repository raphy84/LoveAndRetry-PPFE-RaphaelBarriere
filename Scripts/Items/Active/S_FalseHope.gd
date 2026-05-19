extends Item
class_name FalseHope

@export var projectile_scene: PackedScene

func activate_item() -> void:
	if current_cooldown > 0 or is_effect_active:
		return
		
	if player and projectile_scene:
		var proj = projectile_scene.instantiate()
		
		# Determine shooting direction based on player aim position
		var aim_pos = player.get_aim_position()
		var fire_dir = (aim_pos - player.global_position).normalized()
		if fire_dir == Vector2.ZERO:
			fire_dir = Vector2.RIGHT if player.direction >= 0 else Vector2.LEFT
		
		# Place on current scene root
		var scene_root = player.get_tree().current_scene
		if scene_root:
			proj.global_position = player.global_position + Vector2(0, -8)
			scene_root.add_child(proj)
			
			# Configure modular bullet script if available
			var bullet_node = proj.find_child("Bullet", true, false)
			if bullet_node and bullet_node.has_method("set_direction"):
				bullet_node.set_direction(fire_dir)
			elif proj.has_method("set_direction"):
				proj.set_direction(fire_dir)
			elif "direction" in proj:
				proj.direction = fire_dir
		
		# Trigger the 7-second cooldown
		current_cooldown = cooldown
		AudioManager.play_sfx("shoot")
