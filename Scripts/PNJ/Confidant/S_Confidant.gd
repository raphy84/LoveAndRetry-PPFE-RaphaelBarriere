extends Node2D

@export var character_animator: AnimationPlayer
var item_heal_scene: PackedScene = preload("res://Prefabs/Items/Consumable/SC_ItemHealBig.tscn")
@export var data: PlayerStats
@export var item_spawn_point: Node2D

@onready var design_sprite: Sprite2D = $Design
@onready var zoom_area: Area2D = $ZoomArea
@export var focus_anchor: Node2D

var cam: Camera2D
var has_interacted: bool = false
@export var zoom_level: float = 1.8
var spawned_heal_item_node: Node = null

func _ready() -> void:
	cam = get_viewport().get_camera_2d()
	if data == null:
		data = preload("res://Ressources/Entities/PlayerStats.tres")
		
	call_deferred("_spawn_heal_item")

func _spawn_heal_item() -> void:
	print("[DEBUG] Confidant: Attempting to spawn Heal Item...")
	if item_heal_scene:
		var item_container = item_heal_scene.instantiate()
		var p = get_parent()
		if p:
			p.add_child(item_container)
			print("[DEBUG] Confidant: Item added to parent: ", p.name)
		else:
			get_tree().root.add_child(item_container)
			print("[DEBUG] Confidant: Item added to ROOT (fallback)")
		
		var item_script_node = _find_item_script(item_container)
		if item_script_node:
			spawned_heal_item_node = item_container
			item_script_node.is_shop_item = true
			
			var spawn_pos = item_spawn_point.global_position if is_instance_valid(item_spawn_point) else global_position
			item_container.global_position = spawn_pos
			
			if "Self" in item_script_node and is_instance_valid(item_script_node.Self):
				item_script_node.Self.global_position = spawn_pos
				print("[DEBUG] Confidant: Set global_position to ", spawn_pos)
			
			item_script_node.picked_up.connect(_on_item_picked_up)
			item_script_node.purchase_failed.connect(_on_purchase_failed)
		else:
			print("[ERROR] Confidant: Could not find Item script on spawned container!")
	else:
		print("[WARNING] Confidant: item_heal_scene is NULL")

func _on_item_picked_up(_item: Node) -> void:
	if has_interacted: return
	has_interacted = true
	
	if character_animator:
		character_animator.play("Interact_Disappear")
		
	await get_tree().create_timer(2.0).timeout
	_on_character_disappeared()

func _on_purchase_failed(_item: Node) -> void:
	if character_animator:
		character_animator.play("NotEnoughGold")

func _on_character_disappeared() -> void:
	if character_animator:
		character_animator.play("Character_Disappear")
	
	if cam and cam.has_method("Focus_PNJ"):
		cam.Focus_PNJ(Vector2.ZERO, false)
	
	if zoom_area:
		zoom_area.set_deferred("monitoring", false)
		zoom_area.set_deferred("monitorable", false)
		var shape = zoom_area.get_node_or_null("CollisionShape2D")
		if shape:
			shape.set_deferred("disabled", true)

func _find_item_script(node: Node) -> Node:
	if node.has_method("interact") or node is Item:
		return node
	for child in node.get_children():
		var found = _find_item_script(child)
		if found: return found
	return null

# --- 🔍 Camera Zoom Signals ---
func _on_zoom_area_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		if cam and cam.has_method("Focus_PNJ"):
			var target_pos = focus_anchor.global_position if focus_anchor else global_position
			cam.Focus_PNJ(target_pos, true, zoom_level)

func _on_zoom_area_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		if cam and cam.has_method("Focus_PNJ"):
			cam.Focus_PNJ(Vector2.ZERO, false)
