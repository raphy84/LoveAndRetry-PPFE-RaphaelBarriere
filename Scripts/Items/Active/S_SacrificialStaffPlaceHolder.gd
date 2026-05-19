extends Item
func activate_item() -> void:
	if current_cooldown > 0: return
	if player and player.health_sytem and data:
		player.health_sytem.take_health(25, false)
		data.gold = max(0, data.gold - 10)
		data.datas_Has_Change()
		current_cooldown = cooldown
