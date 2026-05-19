extends Item
var is_applied: bool = false
func _process(delta: float) -> void:
	super._process(delta)
	if not activate: return
	if player and not is_applied:
		is_applied = true
		player.GRAVITY_MULT = player.GRAVITY_MULT * 0.80
