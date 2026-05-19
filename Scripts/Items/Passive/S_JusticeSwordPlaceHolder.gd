extends Item
var active_timer: float = 0.0
var is_active: bool = false
var justice_cooldown: float = 0.0
func _ready() -> void:
	super._ready()
	picked_up.connect(_on_picked_up)
	item_description = "When taking damage, increases Luck by 20 for 4 seconds.\nCooldown: 10s (starts after effect ends)."
func _on_picked_up(_item: Item) -> void:
	if player and player.health_sytem:
		player.health_sytem.gain_damage.connect(_on_damage_taken)
func _on_damage_taken() -> void:
	if not is_active and justice_cooldown <= 0:
		is_active = true
		active_timer = 4.0
		if data:
			data.luck += 20
			data.datas_Has_Change()
func _process(delta: float) -> void:
	super._process(delta)
	if justice_cooldown > 0:
		justice_cooldown -= delta
	if is_active:
		active_timer -= delta
		if active_timer <= 0:
			is_active = false
			justice_cooldown = 10.0
			if data:
				data.luck -= 20
				data.datas_Has_Change()
