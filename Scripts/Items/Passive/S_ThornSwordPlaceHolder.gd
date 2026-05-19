extends Item
func _ready() -> void:
	super._ready()
	picked_up.connect(_on_picked_up)
func _on_picked_up(_item: Item) -> void:
	if player and player.health_sytem:
		player.health_sytem.gain_damage.connect(_on_damage_taken)
func _on_damage_taken() -> void:
	if player:
		var enemies: Array[Node2D] = []
		var scene_root = player.get_tree().current_scene
		if scene_root:
			_find_enemies_recursive(scene_root, enemies)
		for enemy in enemies:
			if is_instance_valid(enemy) and enemy.global_position.distance_to(player.global_position) < 150:
				var enemy_hs = enemy.find_child("HealthSystem", true, false)
				if enemy_hs and enemy_hs.has_method("take_damage"):
					enemy_hs.take_damage(5, 0, player.global_position, false, true)
func _find_enemies_recursive(node: Node, out_array: Array[Node2D]) -> void:
	if node is Ennemy:
		out_array.append(node)
	for child in node.get_children():
		_find_enemies_recursive(child, out_array)
