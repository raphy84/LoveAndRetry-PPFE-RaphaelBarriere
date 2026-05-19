extends Item
class_name WitheredHeart

var decay_timer: float = 0.0

func _ready() -> void:
	super._ready()

func _get_active_player() -> Node2D:
	if is_instance_valid(player):
		return player
	var players = get_tree().get_nodes_in_group("Player")
	if not players.is_empty():
		return players[0]
	return get_tree().root.find_child("Player", true, false)

func _process(delta: float) -> void:
	super._process(delta)
	
	if not activate:
		return
		
	# Cursed decay tick: lose 5 HP every 10 seconds
	decay_timer += delta
	if decay_timer >= 10.0:
		decay_timer = 0.0
		var active_p = _get_active_player()
		if active_p and active_p.health_sytem:
			active_p.health_sytem.take_damage(5, 0.0, active_p.global_position, false, true)

func on_player_dealt_damage(damage_amount: float) -> void:
	if not activate:
		return
	var active_p = _get_active_player()
	if active_p and active_p.health_sytem:
		# Heal the player for 50% of the damage dealt
		var heal_amount = ceil(damage_amount * 0.50)
		if heal_amount > 0:
			active_p.health_sytem.take_health(heal_amount, false)
