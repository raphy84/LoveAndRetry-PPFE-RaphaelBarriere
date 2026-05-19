extends Item
var shield_cooldown: float = 0.0
func _ready() -> void:
	super._ready()
	picked_up.connect(_on_picked_up)
	item_description = "When taking damage below 30% Health, grants invincibility for 2 seconds.\nCooldown: 45s (starts after effect ends)."
func _on_picked_up(_item: Item) -> void:
	if player and player.health_sytem:
		player.health_sytem.gain_damage.connect(_on_damage_taken)
func _on_damage_taken() -> void:
	if shield_cooldown <= 0 and not is_effect_active and player.health_sytem:
		var pct = float(player.health_sytem.current_health) / float(player.health_sytem.max_health)
		if pct <= 0.30:
			is_effect_active = true
			player.health_sytem.invincible = true
			await player.get_tree().create_timer(2.0).timeout
			if is_instance_valid(player) and player.health_sytem:
				player.health_sytem.invincible = false
			shield_cooldown = 45.0
			is_effect_active = false
func _process(delta: float) -> void:
	super._process(delta)
	if shield_cooldown > 0:
		shield_cooldown -= delta
