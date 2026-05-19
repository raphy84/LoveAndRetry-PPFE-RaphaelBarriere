extends Item
func _ready() -> void:
	super._ready()
	picked_up.connect(_on_picked_up)
func _on_picked_up(_item: Item) -> void:
	if player and player.health_sytem:
		player.health_sytem.gain_damage.connect(_on_damage_taken)
func _on_damage_taken() -> void:
	if randf() < 0.30 and player.health_sytem:
		player.health_sytem.take_health(10, false)
