extends Item
func activate_item() -> void:
	if current_cooldown > 0 or is_effect_active: return
	if player and player.health_sytem:
		is_effect_active = true
		player.health_sytem.take_health(10, false)
		if data:
			data.charisma += 5
			data.courage += 5
			data.desire += 5
			data.ego += 5
			data.luck += 5
			data.datas_Has_Change()
		await player.get_tree().create_timer(5.0).timeout
		if data:
			data.charisma -= 5
			data.courage -= 5
			data.desire -= 5
			data.ego -= 5
			data.luck -= 5
			data.datas_Has_Change()
		is_effect_active = false
		current_cooldown = cooldown
