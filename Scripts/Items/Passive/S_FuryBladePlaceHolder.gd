extends Item
var effect_timer: float = 0.0
var active_effect_timer: float = 0.0
func _process(delta: float) -> void:
	super._process(delta)
	if not activate: return
	if is_effect_active:
		active_effect_timer -= delta
		if active_effect_timer <= 0:
			is_effect_active = false
			if data:
				data.courage -= 10
				data.ego -= 10
				data.datas_Has_Change()
	else:
		effect_timer += delta
		if effect_timer >= 10.0:
			effect_timer = 0.0
			is_effect_active = true
			active_effect_timer = 5.0
			if data:
				data.courage += 10
				data.ego += 10
				data.datas_Has_Change()
