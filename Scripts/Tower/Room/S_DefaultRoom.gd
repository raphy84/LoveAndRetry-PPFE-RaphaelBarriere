extends S_ParentRoom
class_name DefaultRoom

@export_category("Monster Spawning")
@export var monster_spawners: Array[S_MonsterSpawner] = []
@export var activation_distance: float = 300.0
@export var min_active_spawners: int = 0
@export var max_active_spawners: int = 3

@export_category("Item Spawning")
@export var item_spawn_chance: float = 0.1
@export var item_spawners: Array[S_ItemSpawner] = []

signal have_item()

var _spawning_triggered: bool = false
var _player: PlayerController = null

func _process(_delta: float) -> void:
	if _spawning_triggered:
		return
	
	if _player == null:
		# Search for the player using its class name or group
		# Assuming PlayerController is the class for the player
		var players = get_tree().get_nodes_in_group("Player")
		if not players.is_empty():
			_player = players[0] as PlayerController
		else:
			# Fallback if group is not set
			_player = get_tree().root.find_child("Player", true, false) as PlayerController
			
		if _player == null:
			return
	
	# Trigger spawns when player arrives at this floor's entry or is inside the room
	# Using Y-axis check to prevent rooms "above" from spawning while in a room "below"
	var entry_y = entry_node.global_position.y
	var player_y = _player.global_position.y
	
	# Assuming tower goes UP (Y decreasing), trigger if player is near entry or inside room vertically
	# 50px buffer below entry, 1500px safety window for room height
	if player_y <= entry_y + 50 and player_y >= entry_y - 1500:
		_trigger_spawns()

func _trigger_spawns() -> void:
	# Set simple flag immediately to prevent re-entry during physics frame wait
	_spawning_triggered = true
	
	# Wait for physics server sync to ensure TileMap collisions are ready
	await get_tree().physics_frame
	
	if monster_spawners.is_empty():
		return
	
	var weight = progression / 100.0
	var max_val = float(min(max_active_spawners, monster_spawners.size()))
	# At weight 0, count is always min_active_spawners.
	# Use linear weight scaling since the TowerGenerator already applies the exponential curve
	var random_factor = randf() * 0.5 + 0.5 # Biased towards higher values [0.5, 1.0]
	var count = int(round(lerp(float(min_active_spawners), max_val, weight * random_factor)))
	
	if weight > 0 and count == 0 and max_val >= 1:
		count = 1 # Ensure at least one enemy if there is progression
	
	# Ensure each spawner node is only used once AND is not inside a wall (Layer 11)
	var unique_spawners: Array[S_MonsterSpawner] = []
	var space_state = get_world_2d().direct_space_state
	
	for s in monster_spawners:
		if s and not unique_spawners.has(s):
			# Intersection check at spawner position
			var query = PhysicsPointQueryParameters2D.new()
			query.position = s.global_position
			query.collision_mask = 1 << 10 # Layer 11 is bit 10
			var results = space_state.intersect_point(query)
			
			if results.is_empty():
				unique_spawners.append(s)
			else:
				print("[DefaultRoom] Skipping Monster Spawner at ", s.global_position, " - Inside wall!")
	
	unique_spawners.shuffle()
	
	for i in range(min(count, unique_spawners.size())):
		unique_spawners[i].spawn_random_monster()
	
	# Item spawning logic
	if not item_spawners.is_empty():
		if randf() < item_spawn_chance:
			# Filter available item spawners that are not in walls
			var valid_item_spawners: Array[S_ItemSpawner] = []
			for s in item_spawners:
				if s:
					var query = PhysicsPointQueryParameters2D.new()
					query.position = s.global_position
					query.collision_mask = 1 << 10
					var results = space_state.intersect_point(query)
					if results.is_empty():
						valid_item_spawners.append(s)
					else:
						print("[DefaultRoom] Skipping Item Spawner at ", s.global_position, " - Inside wall!")
			
			if not valid_item_spawners.is_empty():
				var random_spawner = valid_item_spawners.pick_random()
				var excluded = S_ItemSpawner.get_inventory_excluded_scenes()
				var spawned = random_spawner.spawn_random_excluding(excluded)
				if spawned:
					have_item.emit()
