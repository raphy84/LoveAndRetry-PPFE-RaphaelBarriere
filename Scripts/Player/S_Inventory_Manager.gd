extends TextureRect

@export_category("References")
@export var cells: Array[Control] = []
@export var num_items_label: Label
@export var inventory_anim: AnimationPlayer
@export var drop_button: TextureRect

@export_category("Settings")
@export var max_items_slot: int = 32
@export var selection_color: Color = Color("ac3232")
@export var cursed_drop_color: Color = Color("ababab5a")
@export var normal_drop_color: Color = Color.WHITE

@export_category("Info Panel References")
@export var item_name_label: Label
@export var item_description_label: Label
@export var item_type_label: Label
@export var equip_button: Control
@export var stat_labels: Array[Label] = []
@export var stat_icons: Array[Control] = []
@export var info_panel_elements: Array[Control] = []

var items: Array[Item] = []
var is_open: bool = false
var selected_index: int = -1

var is_waiting_for_slot: bool = false
var item_to_equip: Item = null
@onready var activable_item_box = get_parent().get_node_or_null("MainBackGround/ActivableItemBox")
func _ready() -> void:
	update_inventory_ui()
	# Connect click signal for drop button
	if drop_button:
		drop_button.gui_input.connect(_on_drop_button_gui_input)

func _on_drop_button_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		drop_selected_item()

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("Inventory"):
		toggle_inventory()
		return

	if not is_open:
		return

	# Slot assignment logic
	if is_waiting_for_slot:
		var slot_picked = -1
		if event.is_action_pressed("Item1"):
			slot_picked = 0
		elif event.is_action_pressed("Item2"):
			slot_picked = 1
		elif event.is_action_pressed("Item3"):
			slot_picked = 2
		elif event.is_action_pressed("Inventory_Equip"):
			is_waiting_for_slot = false
			update_selection_visuals()
			return
			
		if slot_picked != -1:
			if activable_item_box and item_to_equip != null:
				activable_item_box.equip_to_slot(item_to_equip, slot_picked)
				AudioManager.play_sfx("inv_equip")
			is_waiting_for_slot = false
			item_to_equip = null
			update_inventory_ui()
			return
		
		# If waiting for slot, ignore other navigation inputs
		if event.is_action_pressed("Inventory_Right") or event.is_action_pressed("Inventory_Left") or event.is_action_pressed("Inventory_Up") or event.is_action_pressed("Inventory_Down") or event.is_action_pressed("Inventory_Drop"):
			return

	# Navigation Logic (using Inventory_* actions)
	var new_index = selected_index
	if event.is_action_pressed("Inventory_Right"):
		new_index += 1
	elif event.is_action_pressed("Inventory_Left"):
		new_index -= 1
	elif event.is_action_pressed("Inventory_Down"):
		new_index += 8
	elif event.is_action_pressed("Inventory_Up"):
		new_index -= 8
	
	if new_index != selected_index:
		# Only allow selecting cells with items
		if new_index >= 0 and new_index < items.size():
			selected_index = new_index
			update_selection_visuals()
			AudioManager.play_sfx("inv_move")

	# Drop Logic
	if event.is_action_pressed("Inventory_Drop"):
		drop_selected_item()
	
	# Equip/Enable Logic
	if event.is_action_pressed("Inventory_Equip"):
		equip_selected_item()

func equip_selected_item() -> void:
	if selected_index >= 0 and selected_index < items.size():
		var item = items[selected_index]
		if item.item_type == Item.ItemType.ACTIVE:
			if item.active_slot > 0:
				if activable_item_box:
					activable_item_box.unequip_item(item)
					update_inventory_ui()
					AudioManager.play_sfx("inv_equip")
			else:
				is_waiting_for_slot = true
				item_to_equip = item
				update_selection_visuals()

func toggle_inventory() -> void:
	is_open = !is_open
	if inventory_anim:
		if is_open:
			is_waiting_for_slot = false
			inventory_anim.play_backwards("OpenClose")
			Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
			# Default selection to first item if available
			if items.size() > 0:
				selected_index = 0
			else:
				selected_index = -1
		else:
			inventory_anim.play("OpenClose")
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
			selected_index = -1
	update_selection_visuals()

func add_item(item: Item) -> bool:
	if items.size() < max_items_slot:
		items.append(item)
		update_inventory_ui()
		return true
	return false

func drop_selected_item() -> void:
	if selected_index >= 0 and selected_index < items.size():
		var item = items[selected_index]
		if not item.is_cursed:
			# Pass player global position for teleportation
			item.drop(owner.global_position)
			AudioManager.play_sfx("inv_drop")
			items.remove_at(selected_index)
			# Move selection to previous item or clamp it
			if items.size() == 0:
				selected_index = -1
			else:
				selected_index = clamp(selected_index, 0, items.size() - 1)
			update_inventory_ui()

func update_selection_visuals() -> void:
	for i in range(cells.size()):
		var cell = cells[i]
		if i == selected_index:
			cell.self_modulate = selection_color
		else:
			cell.self_modulate = Color("2a1515")
	
	if drop_button:
		if selected_index >= 0 and selected_index < items.size() and items[selected_index].is_cursed:
			drop_button.modulate = cursed_drop_color
		else:
			drop_button.modulate = normal_drop_color
	
	# Update Info Panel visibility state
	if selected_index >= 0 and selected_index < items.size():
		for element in info_panel_elements:
			element.visible = true
		update_info_panel(items[selected_index])
	else:
		clear_info_panel()

func update_info_panel(item: Item) -> void:
	if item_name_label: item_name_label.text = item.item_name
	if item_description_label: item_description_label.text = item.item_description
	if item_type_label: 
		match item.item_type:
			Item.ItemType.PASSIVE: item_type_label.text = "PASSIVE"
			Item.ItemType.ACTIVE: item_type_label.text = "ACTIVE"
			Item.ItemType.CONSUMABLE: item_type_label.text = "CONSUMABLE"
	
	# Handle Equip Button visibility/state based on item type
	if equip_button:
		var label_activate = equip_button.get_node_or_null("LabelActivate")
		if item.item_type == Item.ItemType.ACTIVE:
			equip_button.modulate = Color.WHITE
			if label_activate:
				if is_waiting_for_slot and item_to_equip == item:
					label_activate.text = "PRESS \n1, 2, OR 3"
				elif item.active_slot > 0:
					label_activate.text = "UNEQUIP"
				else:
					label_activate.text = "EQUIP"
		else:
			equip_button.modulate = Color("ababab5a")
			if label_activate:
				label_activate.text = "EQUIP"

	# Stats Mapping: Charisma, Patience, Courage, Desire, Luck
	var stat_values = [item.charisma, item.courage, item.desire, item.ego, item.luck]
	
	for i in range(min(stat_values.size(), stat_labels.size())):
		var val = stat_values[i]
		var label = stat_labels[i]
		var icon = stat_icons[i] if i < stat_icons.size() else null
		
		if val == 0:
			label.visible = false
			if icon: icon.visible = false
		else:
			label.visible = true
			if icon: icon.visible = true
			
			var color = Color.GREEN if val > 0 else Color.RED
			label.modulate = color
			if icon: icon.modulate = color
			
			if val > 0:
				label.text = "+" + str(val)
			else:
				label.text = str(val)

func clear_info_panel() -> void:
	if item_name_label: item_name_label.text = ""
	if item_description_label: item_description_label.text = ""
	if item_type_label: item_type_label.text = ""
	for element in info_panel_elements:
		element.visible = false

func update_inventory_ui() -> void:
	# Update Cells visibility based on max_items_slot
	for i in range(cells.size()):
		var cell = cells[i]
		if i < max_items_slot:
			cell.visible = true
			var visual = cell.get_node_or_null("ItemVisual")
			var num_item_label = cell.get_node_or_null("NumItem")
			if visual:
				if i < items.size():
					visual.texture = items[i].item_design.texture
					visual.visible = true
					if num_item_label:
						if items[i].active_slot > 0:
							num_item_label.text = str(items[i].active_slot)
						else:
							num_item_label.text = ""
				else:
					visual.texture = null
					visual.visible = false
					if num_item_label:
						num_item_label.text = ""
		else:
			cell.visible = false

	# Update Number Label
	if num_items_label:
		if items.size() >= max_items_slot:
			num_items_label.text = "FULL"
		else:
			num_items_label.text = str(items.size()) + "/" + str(max_items_slot)
	
	update_selection_visuals()
