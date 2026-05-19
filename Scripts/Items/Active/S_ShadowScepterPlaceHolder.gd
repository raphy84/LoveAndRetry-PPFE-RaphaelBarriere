extends Item
func activate_item() -> void:
	if current_cooldown > 0 or is_effect_active: return
	if data and player:
		is_effect_active = true
		data.courage += 30
		data.datas_Has_Change()
		await player.get_tree().create_timer(8.0).timeout
		if data:
			data.courage -= 30
			data.datas_Has_Change()
		is_effect_active = false
		current_cooldown = cooldown
