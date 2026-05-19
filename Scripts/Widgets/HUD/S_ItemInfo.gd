extends TextureRect
class_name ItemInfoWidget

@export_category("Info Panel References")
@export var item_info_anim: AnimationPlayer
@export var item_name_label: Label
@export var item_description_label: Label
@export var item_type_label: Label
@export var item_visual: TextureRect
@export var stat_labels: Array[Label] = []
@export var stat_icons: Array[Control] = []
@export var stat_groups: Array[Control] = []
@export var action_label: Label
@export var action_label_frame: Control
@export var gold_value_label: Label
@export var gold_logo: Control

var is_widget_open: bool = false

func open(item: Item) -> void:
	if not is_widget_open:
		if item_info_anim: item_info_anim.play_backwards("OpenWidget")
		is_widget_open = true
	update_info_panel(item)

func close() -> void:
	if is_widget_open:
		if item_info_anim: item_info_anim.play("OpenWidget")
		is_widget_open = false

func update_info_panel(item: Item) -> void:
	if item_name_label: item_name_label.text = item.item_name
	if item_description_label: item_description_label.text = item.item_description
	if item_type_label: 
		match item.item_type:
			Item.ItemType.PASSIVE: item_type_label.text = "PASSIVE"
			Item.ItemType.ACTIVE: item_type_label.text = "ACTIVE"
			Item.ItemType.CONSUMABLE: item_type_label.text = "CONSUMABLE"
	
	if item_visual and item.item_design:
		item_visual.texture = item.item_design.texture

	# Gold Display Logic: "FREE" if non-shop or value is 0
	if item.is_shop_item and item.value > 0:
		if gold_value_label: gold_value_label.text = str(item.value)
		if gold_logo: gold_logo.visible = true
	else:
		if gold_value_label: gold_value_label.text = "free"
		if gold_logo: gold_logo.visible = false

	# Action Label Logic
	if action_label:
		if item.is_shop_item and item.value > 0:
			action_label.text = "BUY"
			if action_label_frame:
				if item.data.gold < item.value:
					action_label_frame.modulate = Color(0.5, 0.5, 0.5, 0.7) # Desaturated
				else:
					action_label_frame.modulate = Color.WHITE
		else:
			action_label.text = "TAKE"
			if action_label_frame:
				action_label_frame.modulate = Color.WHITE

	# Stats Mapping: Charisma, Courage, Desire, Ego, Luck
	var stat_values = [item.charisma, item.courage, item.desire, item.ego, item.luck]
	
	for i in range(min(stat_values.size(), stat_labels.size())):
		var val = stat_values[i]
		var label = stat_labels[i]
		var icon = stat_icons[i] if i < stat_icons.size() else null
		var group = stat_groups[i] if i < stat_groups.size() else null
		
		if val == 0:
			if label: label.visible = false
			if icon: icon.visible = false
			if group: group.visible = false
		else:
			if label: label.visible = true
			if icon: icon.visible = true
			if group: group.visible = true
			
			var color = Color.GREEN if val > 0 else Color.RED
			if label:
				label.modulate = color
				label.text = ("+" + str(val)) if val > 0 else str(val)
			if icon: icon.modulate = color
