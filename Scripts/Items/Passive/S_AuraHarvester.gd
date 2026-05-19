extends Item
class_name AuraHarvester

var active_bonus: int = 0
var aura_timer: float = 0.0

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
		
	if aura_timer > 0.0:
		aura_timer -= delta
		if aura_timer <= 0.0:
			# Lost all accumulated aura bonus
			if active_bonus > 0:
				if data:
					data.charisma -= active_bonus
					data.datas_Has_Change()
				active_bonus = 0
				print("[Aura Harvester] Aura expired. Lost accumulated charisma bonus.")

func on_player_dealt_damage(_damage_amount: float) -> void:
	if not activate:
		return
	
	# Strike enemy -> add 15 charisma and reset/refresh 3s timer
	active_bonus += 15
	if data:
		data.charisma += 15
		data.datas_Has_Change()
	aura_timer = 3.0

func drop(drop_position: Vector2) -> void:
	# Crucial: clean up any active aura bonus upon dropping the item to prevent permanent stat leakage
	if active_bonus > 0:
		if data:
			data.charisma -= active_bonus
			data.datas_Has_Change()
		active_bonus = 0
	super.drop(drop_position)
