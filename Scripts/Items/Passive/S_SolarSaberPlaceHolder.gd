extends Item
var heal_timer: float = 0.0
func _process(delta: float) -> void:
	super._process(delta)
	if not activate: return
	heal_timer += delta
	if heal_timer >= 12.0:
		heal_timer = 0.0
		if player and player.health_sytem:
			player.health_sytem.take_health(3, false)
