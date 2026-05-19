extends Item

@export_category("Storm Staff Settings")
@export var base_damage: float = 10.0
@export var knockback_force: float = 300.0
@export var effect_range: float = 250.0

func activate_item() -> void:
	if current_cooldown > 0:
		return
		
	if player:
		var enemies: Array[Node2D] = []
		var scene_root = player.get_tree().current_scene
		if scene_root:
			_find_enemies_recursive(scene_root, enemies)
			
		for enemy in enemies:
			if is_instance_valid(enemy):
				var dist = enemy.global_position.distance_to(player.global_position)
				if dist <= effect_range:
					# Find the specific child node that implements take_damage
					var enemy_hs = null
					if enemy.has_method("take_damage"):
						enemy_hs = enemy
					else:
						for child in enemy.get_children():
							if child.has_method("take_damage"):
								enemy_hs = child
								break
								
					if enemy_hs:
						# Cynics-style Charisma scaling
						var final_damage: float = base_damage
						if data:
							final_damage = ceil(base_damage * (1 + data.charisma * 0.01))
							
						# Inflict damage & propel away using player's global position as the center
						enemy_hs.take_damage(final_damage, knockback_force, player.global_position, false, true)
						
		current_cooldown = cooldown

func _find_enemies_recursive(node: Node, out_array: Array[Node2D]) -> void:
	if node is Node2D and not _is_player_or_player_child(node):
		# Identify if this Node2D is a damageable entity by checking if it or a child has "take_damage"
		var is_damageable = false
		if node.has_method("take_damage"):
			is_damageable = true
		else:
			for child in node.get_children():
				if child.has_method("take_damage"):
					is_damageable = true
					break
		if is_damageable and not out_array.has(node):
			out_array.append(node)
			
	for child in node.get_children():
		_find_enemies_recursive(child, out_array)

func _is_player_or_player_child(node: Node) -> bool:
	var current = node
	while current != null:
		if current.name == "Player" or current.is_in_group("Player"):
			return true
		current = current.get_parent()
	return false
