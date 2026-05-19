extends Item
var active_timer: float = 0.0
var is_active: bool = false
var sneaky_cooldown: float = 0.0
func _ready() -> void:
	super._ready()
	picked_up.connect(_on_picked_up)
	item_description = "When jumping, increases Patience by 15 for 4 seconds.\nCooldown: 8s (starts after effect ends)."
func _on_picked_up(_item: Item) -> void:
	if player:
		player.jumped.connect(_on_jumped)
func _on_jumped() -> void:
	if not is_active and sneaky_cooldown <= 0:
		is_active = true
		active_timer = 4.0
		if data:
			data.courage += 15
			data.datas_Has_Change()
func _process(delta: float) -> void:
	super._process(delta)
	if sneaky_cooldown > 0:
		sneaky_cooldown -= delta
	if is_active:
		active_timer -= delta
		if active_timer <= 0:
			is_active = false
			sneaky_cooldown = 8.0
			if data:
				data.courage -= 15
				data.datas_Has_Change()
