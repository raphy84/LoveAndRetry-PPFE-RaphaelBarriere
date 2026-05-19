extends Item
var is_active: bool = false
func _process(delta: float) -> void:
	super._process(delta)
	if not activate: return
	if player and player.health_sytem:
		var low_hp = float(player.health_sytem.current_health) / float(player.health_sytem.max_health) < 0.50
		if low_hp and not is_active:
			is_active = true
			if data:
				data.luck += 25
				data.datas_Has_Change()
		elif not low_hp and is_active:
			is_active = false
			if data:
				data.luck -= 25
				data.datas_Has_Change()
