extends Node2D
@export_category("References")
@export var spawners: Array[S_ItemSpawner] = []
@export var character_animator: AnimationPlayer
@export var proximity_area: Area2D
@export var focus_anchor: Node2D
@export var zoom_level: float = 2.0
var has_spawned: bool = false
var items_on_sale: int = 0
var cam: Camera2D
var _player_ref: Node2D = null

var _spawned_scenes: Array[PackedScene] = []

func _ready() -> void:
	cam = get_viewport().get_camera_2d()
	
	if proximity_area:
		proximity_area.body_entered.connect(_on_proximity_entered)
		proximity_area.body_exited.connect(_on_proximity_exited)

func _on_proximity_entered(body: Node2D) -> void:
	if body.name == "Player":
		_player_ref = body
		if cam and cam.has_method("Focus_PNJ"):
			var target_pos = focus_anchor.global_position if focus_anchor else proximity_area.global_position
			cam.Focus_PNJ(target_pos, true, zoom_level)
		if not has_spawned:
			has_spawned = true
			call_deferred("_trigger_spawns")

func _on_proximity_exited(body: Node2D) -> void:
	if body.name == "Player":
		if cam and cam.has_method("Focus_PNJ"):
			cam.Focus_PNJ(Vector2.ZERO, false)

func _trigger_spawns() -> void:
	items_on_sale = 0
	var inv_excluded: Array[PackedScene] = _get_inventory_excluded_scenes()
	for spawner in spawners:
		if spawner:
			var excluded = _spawned_scenes + inv_excluded
			var spawned_node = spawner.spawn_random_excluding(excluded)
			if spawned_node:
				var item = _find_item_script(spawned_node)
				if item:
					items_on_sale += 1
					item.is_shop_item = true
					item.Self.global_position = spawner.global_position
					_setup_item_interaction(item)
					# Enregistre la scène utilisée pour ce cycle
					_spawned_scenes.append(spawner.last_spawned_scene)

func _find_item_script(node: Node) -> Item:
	if node is Item:
		return node
	for child in node.get_children():
		if child is Item:
			return child
	return null

func _setup_item_interaction(item: Item) -> void:
	item.purchased.connect(func(_i): 
		items_on_sale -= 1
		_check_all_items_purchased()
	)

func _check_all_items_purchased() -> void:
	if items_on_sale > 0:
		return
	
	# All items purchased
	if character_animator:
		if character_animator.has_animation("Character_Disappear"):
			character_animator.play("Character_Disappear")
	
	if cam and cam.has_method("Focus_PNJ"):
		cam.Focus_PNJ(Vector2.ZERO, false)
	
	if proximity_area:
		proximity_area.set_deferred("monitoring", false)
		proximity_area.set_deferred("monitorable", false)
		var shape = proximity_area.get_node_or_null("CollisionShape2D")
		if shape:
			shape.set_deferred("disabled", true)



func reset_spawns() -> void:
	has_spawned = false
	_spawned_scenes.clear()
	items_on_sale = 0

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
