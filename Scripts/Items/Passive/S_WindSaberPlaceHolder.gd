extends Item
var active_timer: float = 0.0
var is_active: bool = false
var wind_cooldown: float = 0.0
func _ready() -> void:
	super._ready()
	picked_up.connect(_on_picked_up)
	item_description = "When jumping, increases Courage by 5 for 3 seconds.\nCooldown: 6s (starts after effect ends)."
func _on_picked_up(_item: Item) -> void:
	if player:
		player.jumped.connect(_on_jumped)
func _on_jumped() -> void:
	if not is_active and wind_cooldown <= 0:
		is_active = true
		active_timer = 3.0
		if data:
			data.desire += 5
			data.datas_Has_Change()
func _process(delta: float) -> void:
	super._process(delta)
	if wind_cooldown > 0:
		wind_cooldown -= delta
	if is_active:
		active_timer -= delta
		if active_timer <= 0:
			is_active = false
			wind_cooldown = 6.0
			if data:
				data.desire -= 5
				data.datas_Has_Change()
