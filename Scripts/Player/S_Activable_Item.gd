extends GridContainer

@export var slots: Array[Control] = []
var active_items: Array[Item] = [null, null, null]

func _ready() -> void:
	# Automatically find children if slots array is empty
	if slots.size() == 0:
		slots.append(get_node_or_null("Item1"))
		slots.append(get_node_or_null("Item2"))
		slots.append(get_node_or_null("Item3"))
		
	# Clear visuals at start
	for slot in slots:
		if slot:
			var visual = slot.get_node_or_null("ItemVisual")
			if visual:
				visual.texture = null
			var sec_time = slot.get_node_or_null("SecTime")
			if sec_time:
				sec_time.visible = false

func equip_to_slot(item: Item, slot_index: int) -> void:
	if slot_index < 0 or slot_index >= 3:
		return
		
	if item.active_slot > 0:
		unequip_item(item)
		
	if active_items[slot_index] != null:
		unequip_item(active_items[slot_index])
		
	active_items[slot_index] = item
	item.active_slot = slot_index + 1
	
	if slots.size() > slot_index and slots[slot_index] != null:
		var visual = slots[slot_index].get_node_or_null("ItemVisual")
		if visual and item.item_design:
			visual.texture = item.item_design.texture

func unequip_item(item: Item) -> void:
	var slot_index = item.active_slot - 1
	if slot_index >= 0 and slot_index < 3:
		if active_items[slot_index] == item:
			active_items[slot_index] = null
			if slots.size() > slot_index and slots[slot_index] != null:
				var visual = slots[slot_index].get_node_or_null("ItemVisual")
				if visual:
					visual.texture = null
	item.active_slot = 0

func _input(event: InputEvent) -> void:
	var inv = owner.get_node_or_null("CanvasLayer/Parent/InventoryBackGround")
	if inv and inv.is_open:
		return
		
	if event.is_action_pressed("Item1"):
		_try_activate_slot(0)
	elif event.is_action_pressed("Item2"):
		_try_activate_slot(1)
	elif event.is_action_pressed("Item3"):
		_try_activate_slot(2)

func _try_activate_slot(slot_index: int) -> void:
	if slot_index >= 0 and slot_index < 3:
		var item = active_items[slot_index]
		if item:
			if item.current_cooldown <= 0 and not item.is_effect_active:
				item.activate_item()
				AudioManager.play_sfx("item_active")

func _process(_delta: float) -> void:
	for i in range(active_items.size()):
		var item = active_items[i]
		var slot = slots[i]
		if slot:
			var sec_time = slot.get_node_or_null("SecTime")
			var num_item = slot.get_node_or_null("NumItem")
			
			if item and item.current_cooldown > 0:
				# Cooldown active
				slot.self_modulate = Color("c6b974")
				if num_item: num_item.self_modulate = Color("8a7200")
				
				if sec_time:
					sec_time.visible = true
					sec_time.text = str(int(ceil(item.current_cooldown))) + "s"
			elif item and item.is_effect_active:
				# Effect is active, but cooldown hasn't started yet
				slot.self_modulate = Color("5c7ec6") # Active blue modulation
				if num_item: num_item.self_modulate = Color("2a448a")
				
				if sec_time:
					sec_time.visible = false # Mask seconds text
			else:
				# Normal state
				slot.self_modulate = Color("2a1515")
				if num_item: num_item.self_modulate = Color("ac3232")
				
				if sec_time:
					sec_time.visible = false
