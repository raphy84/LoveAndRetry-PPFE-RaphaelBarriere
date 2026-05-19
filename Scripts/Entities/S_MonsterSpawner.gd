extends Node2D
class_name S_MonsterSpawner

@export var enemy_prefabs: Array[PackedScene] = []

func spawn_random_monster() -> Node2D:
	if enemy_prefabs.is_empty():
		return null
	
	var random_index = randi() % enemy_prefabs.size()
	var prefab = enemy_prefabs[random_index]
	
	if prefab:
		var enemy = prefab.instantiate()
		# Set position before adding to tree to avoid being at (0,0) for one frame
		enemy.position = position
		get_parent().add_child(enemy)
		return enemy
	
	return null
