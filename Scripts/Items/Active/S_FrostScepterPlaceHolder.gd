extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player:
		var enemies: Array[Node2D] = []
		var scene_root = player.get_tree().current_scene
		if scene_root:
			_find_enemies_recursive(scene_root, enemies)
		for enemy in enemies:
			if is_instance_valid(enemy):
				enemy.velocity = enemy.velocity * 0.2
		current_cooldown = cooldown
func _find_enemies_recursive(node: Node, out_array: Array[Node2D]) -> void:
	if node is Ennemy:
		out_array.append(node)
	for child in node.get_children():
		_find_enemies_recursive(child, out_array)
