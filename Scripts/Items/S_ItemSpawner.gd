extends Node2D
class_name S_ItemSpawner
enum ItemType {DEFAULT, RARE, EPIC}
@export_group("Item Lists")
@export var default_items: Array[PackedScene] = []
@export var rare_items: Array[PackedScene] = []
@export var epic_items: Array[PackedScene] = []
@export_group("Spawn Probabilities")
@export_range(0, 100) var weight_default: float = 60.0
@export_range(0, 100) var weight_rare: float = 30.0
@export_range(0, 100) var weight_epic: float = 10.0

var last_spawned_scene: PackedScene = null

func spawn_random() -> Node2D:
	return spawn_random_excluding([])

func spawn_random_excluding(excluded: Array[PackedScene]) -> Node2D:
	var total_weight = weight_default + weight_rare + weight_epic
	if total_weight <= 0:
		return null

	# On construit l'ordre de tentative selon le tirage aléatoire
	var order: Array[ItemType] = []
	var roll = randf() * total_weight
	if roll < weight_default:
		order = [ItemType.DEFAULT, ItemType.RARE, ItemType.EPIC]
	elif roll < weight_default + weight_rare:
		order = [ItemType.RARE, ItemType.DEFAULT, ItemType.EPIC]
	else:
		order = [ItemType.EPIC, ItemType.DEFAULT, ItemType.RARE]

	# Tente chaque catégorie dans l'ordre jusqu'à trouver un item disponible
	for type in order:
		var result = spawn_from_category_excluding(type, excluded)
		if result != null:
			return result

	return null

func spawn_from_category(type: ItemType) -> Node2D:
	return spawn_from_category_excluding(type, [])

func spawn_from_category_excluding(type: ItemType, excluded: Array[PackedScene]) -> Node2D:
	var target_array: Array[PackedScene] = []
	
	match type:
		ItemType.DEFAULT:
			target_array = default_items
		ItemType.RARE:
			target_array = rare_items
		ItemType.EPIC:
			target_array = epic_items
	
	if target_array.is_empty():
		push_warning("S_ItemSpawner: Targeted item array is empty!")
		return null
	
	var available: Array[PackedScene] = []
	for scene in target_array:
		if scene not in excluded:
			if _can_scene_spawn(scene):
				available.append(scene)
	
	if available.is_empty():
		push_warning("S_ItemSpawner: No available items after exclusion!")
		return null
	
	var random_index = randi() % available.size()
	var prefab = available[random_index]
	
	if prefab:
		last_spawned_scene = prefab
		var item = prefab.instantiate()
		get_parent().add_child(item)
		item.global_position = global_position
		# Tag the item with its source scene so inventory exclusion can work
		var item_script = _find_item_script(item)
		if item_script:
			item_script.item_source_scene = prefab
		return item
	return null

func _can_scene_spawn(scene: PackedScene) -> bool:
	# Optimization: check if we need to restrict Inventory Pack
	# We check the player's max slots
	var players = get_tree().get_nodes_in_group("Player")
	if players.is_empty():
		return true
		
	var inv = players[0].find_child("InventoryBackGround", true, false)
	if inv and "max_items_slot" in inv and inv.max_items_slot >= 32:
		# Check if the scene is an Inventory Pack without instantiating if possible
		# But instantiating is the safest way to check the script type
		var state = scene.get_state()
		for i in range(state.get_node_count()):
			for j in range(state.get_node_property_count(i)):
				if state.get_node_property_name(i, j) == "script":
					var script = state.get_node_property_value(i, j)
					if script and script.get_base_script() and script.get_instance_base_type() == "Item":
						# This is a bit complex for a simple script check.
						pass
		
		# Simpler: instantiate once to check type (instantiate is fast in Godot for small scenes)
		var temp_instance = scene.instantiate()
		var item_script = _find_item_script(temp_instance)
		var is_pack = item_script != null and "slots_to_add" in item_script
		temp_instance.queue_free()
		if is_pack:
			return false
			
	return true

func _find_item_script(node: Node) -> Item:
	if node is Item:
		return node
	for child in node.get_children():
		var found = _find_item_script(child)
		if found: return found
	return null

static func get_inventory_excluded_scenes() -> Array[PackedScene]:
	var excluded: Array[PackedScene] = []
	for player in Engine.get_main_loop().get_nodes_in_group("Player"):
		var inv = player.find_child("InventoryBackGround", true, false)
		if inv and "items" in inv:
			for item in inv.items:
				if item and item.item_source_scene:
					excluded.append(item.item_source_scene)
	return excluded
