extends Item
var gold_timer: float = 0.0
func _process(delta: float) -> void:
	super._process(delta)
	if not activate: return
	gold_timer += delta
	if gold_timer >= 8.0:
		gold_timer = 0.0
		if data:
			data.gold += 1
			data.datas_Has_Change()
