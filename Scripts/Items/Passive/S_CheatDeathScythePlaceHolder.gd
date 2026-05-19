extends Item
var cheat_death_cooldown: float = 0.0
func _ready() -> void:
	super._ready()
	picked_up.connect(_on_picked_up)
	item_description = "Prevents fatal damage once, restoring Health to 30.\nCooldown: 90s."
func _on_picked_up(_item: Item) -> void:
	if player and player.health_sytem:
		if player.health_sytem.has_signal("pre_death"):
			player.health_sytem.pre_death.connect(_on_pre_death)
		else:
			player.health_sytem.died.connect(_on_died_fallback)
func _on_pre_death(hs: Node2D) -> void:
	if cheat_death_cooldown <= 0 and hs:
		hs.current_health = 30
		hs.take_health(0, false) # refresh visuals
		cheat_death_cooldown = 90.0
		print("CheatDeathScythe triggered! Death prevented.")
func _on_died_fallback() -> void:
	if cheat_death_cooldown <= 0 and player and player.health_sytem:
		player.health_sytem.current_health = 30
		player.health_sytem.take_health(0, false)
		cheat_death_cooldown = 90.0
		print("CheatDeathScythe fallback triggered!")
func _process(delta: float) -> void:
	super._process(delta)
	if cheat_death_cooldown > 0:
		cheat_death_cooldown -= delta
