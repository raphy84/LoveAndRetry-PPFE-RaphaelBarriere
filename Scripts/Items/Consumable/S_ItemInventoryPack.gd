extends Item
class_name ItemInventoryPack

@export_category("Inventory Pack")
@export var slots_to_add: int = 4

func on_consume(actor: Node2D) -> void:
	# Find the Inventory manager on the actor or its children
	var inv = actor.find_child("InventoryBackGround", true, false)
	if inv:
		var current_max = inv.max_items_slot
		if current_max < 32:
			# Calculate new max, capped at 32
			var new_max = min(32, current_max + slots_to_add)
			inv.max_items_slot = new_max
			
			# Refresh the UI grid visibility
			if inv.has_method("update_inventory_ui"):
				inv.update_inventory_ui()
			
			print("[ItemInventoryPack] Inventory expanded from ", current_max, " to ", new_max)
		else:
			print("[ItemInventoryPack] Inventory already at maximum capacity.")
	else:
		push_warning("[ItemInventoryPack] Could not find InventoryBackGround on actor!")
