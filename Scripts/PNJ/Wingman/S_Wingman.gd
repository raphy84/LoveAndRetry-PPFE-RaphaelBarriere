extends Node2D

@export_category("References")
@export var spawners: Array[S_ItemSpawner] = []
@export var reroll_spawn_point: Node2D
var item_reroll_scene: PackedScene = preload("res://Prefabs/Items/Consumable/SC_ItemReroll.tscn")
@export var fail_animator: AnimationPlayer
@export var proximity_area: Area2D
@export var focus_anchor: Node2D
@export var zoom_level: float = 4.0
@export var data: PlayerStats

@export_category("Spawning Settings")
@export var max_rerolls: int = 3
@export var default_chance: int = 45
@export var passive_chance: int = 35
@export var active_chance: int = 20

var has_spawned: bool = false
var item_picked: bool = false
var cam: Camera2D
var _player_ref: Node2D = null
var current_items: Array[Item] = []
var last_category: S_ItemSpawner.ItemType = S_ItemSpawner.ItemType.DEFAULT
var reroll_count: int = 0
var current_reroll_item: Node = null

func _ready() -> void:
	add_to_group("Wingman")
	cam = get_viewport().get_camera_2d()
	
	if proximity_area:
		proximity_area.body_entered.connect(_on_proximity_entered)
		proximity_area.body_exited.connect(_on_proximity_exited)
		
	if data == null:
		data = preload("res://Ressources/Entities/PlayerStats.tres")

func _on_proximity_entered(body: Node2D) -> void:
	if body.name == "Player":
		_player_ref = body
		if cam and cam.has_method("Focus_PNJ"):
			var target_pos = focus_anchor.global_position if focus_anchor else proximity_area.global_position
			cam.Focus_PNJ(target_pos, true, zoom_level)
		
		if not has_spawned:
			has_spawned = true
			call_deferred("_spawn_new_set")

func _on_proximity_exited(body: Node2D) -> void:
	if body.name == "Player":
		if cam and cam.has_method("Focus_PNJ"):
			cam.Focus_PNJ(Vector2.ZERO, false)

func _spawn_new_set(category_set: bool = false) -> void:
	_clear_items()
	
	var inv_excluded: Array[PackedScene] = _get_inventory_excluded_scenes()
	
	if not category_set:
		last_category = _pick_random_category()
	
	# Si la catégorie choisie est entièrement dans l'inventaire, chercher un fallback
	if not _has_available_items(last_category, inv_excluded):
		var fallback_order: Array[S_ItemSpawner.ItemType] = []
		for cat in [S_ItemSpawner.ItemType.DEFAULT, S_ItemSpawner.ItemType.RARE, S_ItemSpawner.ItemType.EPIC]:
			if cat != last_category:
				fallback_order.append(cat)
		fallback_order.shuffle()
		for cat in fallback_order:
			if _has_available_items(cat, inv_excluded):
				last_category = cat
				break

	var spawned_scenes: Array[PackedScene] = []
	for spawner in spawners:
		var excluded = spawned_scenes + inv_excluded
		var spawned_node = spawner.spawn_from_category_excluding(last_category, excluded)
		if spawned_node:
			var item = _find_item_script(spawned_node)
			if item:
				item.is_shop_item = true
				item.value = 0
				item.Self.global_position = spawner.global_position
				item.picked_up.connect(_on_item_picked_up)
				current_items.append(item)
				spawned_scenes.append(spawner.last_spawned_scene)
				
	_spawn_reroll_item()

func _spawn_reroll_item() -> void:
	print("[DEBUG] Wingman: Attempting to spawn Reroll Item...")
	if item_reroll_scene and reroll_spawn_point and reroll_count < max_rerolls:
		var item_container = item_reroll_scene.instantiate()
		var p = get_parent()
		if p:
			p.add_child(item_container)
			print("[DEBUG] Wingman: Item added to parent: ", p.name)
		else:
			get_tree().root.add_child(item_container)
			print("[DEBUG] Wingman: Item added to ROOT (fallback)")
			
		item_container.global_position = reroll_spawn_point.global_position
		
		var item = _find_item_script(item_container)
		if item:
			item.is_shop_item = true
			if "Self" in item and is_instance_valid(item.Self):
				item.Self.global_position = reroll_spawn_point.global_position
				print("[DEBUG] Wingman: Spawning Reroll Item at ", reroll_spawn_point.global_position)
				
			current_reroll_item = item_container
			item.purchase_failed.connect(_on_reroll_purchase_failed)
		else:
			print("[ERROR] Wingman: Could not find Item script on spawned container!")
	elif not item_reroll_scene:
		print("[WARNING] Wingman: item_reroll_scene is NULL")

func _pick_random_category() -> S_ItemSpawner.ItemType:
	var roll = randi_range(1, 100)
	if roll <= default_chance:
		return S_ItemSpawner.ItemType.DEFAULT
	elif roll <= default_chance + passive_chance:
		return S_ItemSpawner.ItemType.RARE
	else:
		return S_ItemSpawner.ItemType.EPIC

func _on_item_picked_up(picked_item: Item) -> void:
	if item_picked:
		return
	item_picked = true
	
	for item in current_items:
		if is_instance_valid(item) and item.pickupZone:
			item.pickupZone.set_deferred("monitoring", false)
			item.pickupZone.set_deferred("monitorable", false)
			item.pickupZone.set_collision_layer_value(1, false)
	
	var items_to_cleanup = []
	for item in current_items:
		if item != picked_item:
			items_to_cleanup.append(item)
			_disable_and_fade_item(item)
			
	if is_instance_valid(current_reroll_item):
		var item = _find_item_script(current_reroll_item)
		if item:
			_disable_and_fade_item(item)
			items_to_cleanup.append(item)
	
	_cleanup_unselected_items_deferred(items_to_cleanup)
	current_items.clear()
	
	if fail_animator:
		if reroll_count < max_rerolls:
			if fail_animator.has_animation("Interact_Disappear"):
				fail_animator.play("Interact_Disappear")
		
		await get_tree().create_timer(2.0).timeout
		
		if fail_animator.has_animation("Character_Disappear"):
			fail_animator.play("Character_Disappear")
		
		if proximity_area:
			proximity_area.set_deferred("monitoring", false)

func _disable_and_fade_item(item: Item) -> void:
	if not is_instance_valid(item): return
	
	if item.pickupZone:
		item.pickupZone.set_deferred("monitoring", false)
		item.pickupZone.set_deferred("monitorable", false)
		item.pickupZone.set_collision_layer_value(1, false)
	
	if item.Self:
		item.Self.set_collision_layer_value(16, false)
		
	if item.globalAnimator and item.globalAnimator.has_animation("PickUpHidden"):
		item.globalAnimator.play("PickUpHidden")

func _cleanup_unselected_items_deferred(items: Array) -> void:
	await get_tree().create_timer(0.6).timeout
	for item in items:
		if is_instance_valid(item) and is_instance_valid(item.Self):
			item.Self.queue_free()

func _trigger_reroll(_player_node: Node2D = null) -> void:
	if current_items.is_empty() and has_spawned:
		return
	
	if reroll_count >= max_rerolls:
		return
		
	# Money is already deducted by the Shop item logic in S_ItemParent.gd
	reroll_count += 1
	
	for item in current_items:
		_disable_and_fade_item(item)
		
	await get_tree().create_timer(1.0).timeout
	call_deferred("_spawn_new_set", true)
	
	if reroll_count >= max_rerolls:
		if fail_animator and fail_animator.has_animation("Interact_Disappear"):
			fail_animator.play("Interact_Disappear")

func _on_reroll_purchase_failed(_item: Node) -> void:
	if fail_animator:
		fail_animator.play("NotEnoughGold")

func _clear_items() -> void:
	for item in current_items:
		if is_instance_valid(item) and is_instance_valid(item.Self):
			item.Self.queue_free()
	current_items.clear()
	
	if is_instance_valid(current_reroll_item):
		current_reroll_item.queue_free()
		current_reroll_item = null

func _find_item_script(node: Node) -> Item:
	if node.has_method("interact") or node is Item: # Allow finding Reroll variant
		return node
	for child in node.get_children():
		var found = _find_item_script(child)
		if found: return found
	return null

func _has_available_items(category: S_ItemSpawner.ItemType, inv_excluded: Array[PackedScene]) -> bool:
	# Vérifie si au moins un spawner a un item disponible dans la catégorie donnée
	for spawner in spawners:
		var pool: Array[PackedScene] = []
		match category:
			S_ItemSpawner.ItemType.DEFAULT: pool = spawner.default_items
			S_ItemSpawner.ItemType.RARE:    pool = spawner.rare_items
			S_ItemSpawner.ItemType.EPIC:    pool = spawner.epic_items
		for scene in pool:
			if scene not in inv_excluded:
				return true
	return false

func _get_inventory_excluded_scenes() -> Array[PackedScene]:
	var excluded: Array[PackedScene] = []
	if not is_instance_valid(_player_ref):
		return excluded
	var inv = _player_ref.find_child("InventoryBackGround", true, false)
	if inv and "items" in inv:
		for item in inv.items:
			if item and item.item_source_scene:
				excluded.append(item.item_source_scene)
	return excluded
