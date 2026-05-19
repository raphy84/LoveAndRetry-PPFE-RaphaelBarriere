extends Item
var is_active: bool = false
func _process(delta: float) -> void:
	super._process(delta)
	if not activate: return
	if player and player.health_sytem:
		var is_full = player.health_sytem.current_health >= player.health_sytem.max_health
		if is_full and not is_active:
			is_active = true
			if data:
				data.charisma += 15
				data.datas_Has_Change()
		elif not is_full and is_active:
			is_active = false
			if data:
				data.charisma -= 15
				data.datas_Has_Change()
