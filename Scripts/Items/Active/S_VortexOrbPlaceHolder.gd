extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if data:
		data.gold += 5
		data.datas_Has_Change()
		current_cooldown = cooldown
