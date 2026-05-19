extends Node2D

@export_category("References")
@export var player: Node2D
@export var interact_area: Area2D
@export var interact_visual: Sprite2D
@export var numbers_effect: PackedScene
var closest_item: Item = null

@export_category("UI References")
@export var item_info_widget: ItemInfoWidget

signal shop_item_detected(detected: bool)

func _process(_delta: float) -> void:
	_in_taking_object()

var last_closest_item: Item = null
var last_closest_area: Area2D = null
func _in_taking_object() -> void:
	var overlapping_areas = interact_area.get_overlapping_areas()
	var closest_area = null
	var closest_distance = INF
	for area in overlapping_areas:
		if area.has_method("interact"):
			var dist = player.global_position.distance_to(area.global_position)
			if dist < closest_distance:
				closest_distance = dist
				closest_area = area

	if closest_area != null:
		var found = _find_item_in(closest_area)
		var is_buyable = false
		if found:
			if found.is_shop_item == true and found.value > 0:
				closest_item = found
				is_buyable = true
			else:
				closest_item = found # Keep it as closest item even if not buyable for info panel
				is_buyable = false
		else:
			# Extra check for other things like merchants (Confidant) or Reroll (Wingman)
			var node = closest_area
			while node != null:
				var parent = node.get_parent()
				if parent:
					if ("price" in parent and parent.price > 0) or ("value" in parent and parent.value > 0) or ("reroll_price" in parent and parent.reroll_price > 0):
						is_buyable = true
						break
				node = parent
			closest_item = null
		
		shop_item_detected.emit(is_buyable)
	else:
		closest_item = null
		shop_item_detected.emit(false)

	if last_closest_item != closest_item:
		last_closest_item = closest_item
		if item_info_widget:
			if closest_item != null:
				item_info_widget.open(closest_item)
			else:
				item_info_widget.close()


	if last_closest_area != closest_area:
		last_closest_area = closest_area
		if closest_area != null:
			AudioManager.play_sfx("interact_focus")

	if closest_area != null:
		interact_visual.visible = true
		interact_visual.global_position = closest_area.global_position
		if Input.is_action_just_pressed("Interact"):
			closest_area.interact(player)
	else:
		interact_visual.visible = false

func _find_item_in(area: Area2D) -> Item:
	var parent = area.get_parent()
	if parent is Item:
		return parent
	for child in parent.get_children():
		if child is Item:
			return child
	return null

func spawn_gold_effect(amount: int, effect_position: Vector2) -> void:
	var effect: NumbersEffect = get_numbers_effect()
	if effect:
		effect.play(amount, effect_position, "Gold")

func get_numbers_effect() -> NumbersEffect:
	for child in get_tree().current_scene.get_children():
		if child is NumbersEffect and child.InUse == false:
			return child
	if numbers_effect:
		var effect := numbers_effect.instantiate() as NumbersEffect
		get_tree().current_scene.add_child(effect)
		return effect
	return null
