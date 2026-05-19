extends Node2D

@export var root_tower: Node2D
@export var current_size: S_ParentRoom.RoomSize = S_ParentRoom.RoomSize.giant
@export var default_rooms: Array[PackedScene] = []
@export var safe_rooms: Array[PackedScene] = []
@export var fight_rooms: Array[PackedScene] = []
@export var boss_room: PackedScene
@export var num_floor: int = 10
@export var monster : PlayerStats = preload("res://Ressources/Entities/MonstersStats.tres")

@export_group("Constraints")
@export var min_non_fight_rooms: int = 3
@export var max_non_fight_rooms: int = 5
@export var min_fight_rooms: int = 1
@export var max_fight_rooms: int = 2
@export var progression_curve_exponent: float = 0.5 # 0.5 = fast start, 1.0 = linear, 2.0 = slow start

var _previous_exit_node: Node2D
var _previous_exit_size: S_ParentRoom.RoomSize
var _previous_room_scene: PackedScene = null
var _non_fight_count: int = 0
var _fight_count: int = 0
var _seed_array: Array[String] = []

func _ready():
	monster.reset()
	generate_tower()
	AudioManager.play_sfx("level_start")

func generate_tower():
	if not root_tower:
		root_tower = self
	
	_previous_exit_node = root_tower
	_previous_exit_size = current_size
	
	for i in range(num_floor):
		var room_type = _decide_room_type(i == 0)
		var room_instance = _instantiate_valid_room(room_type)
		
		if room_instance:
			# Progression starts at 0 for first two rooms (i=0, i=1)
			# Then follows a power curve (ratio^exponent) for a fast start and slow finish
			var prog: float = 0.0
			if i > 1:
				var ratio = (float(i - 1) / float(num_floor - 2)) # num_floor - 2 because we start at i=2
				prog = pow(ratio, progression_curve_exponent) * 90.0
			
			room_instance.progression = prog
			_place_room(room_instance)
			_update_counters(room_instance)
			_seed_array.append(room_instance.room_name)
		else:
			push_error("Could not find a valid room for floor %d of type %s" % [i, room_type])
	
	if boss_room:
		var boss_instance = boss_room.instantiate()
		if boss_instance is S_ParentRoom:
			boss_instance.progression = 100.0
			_place_room(boss_instance)
			_seed_array.append("BossRoom")
		else:
			push_error("Boss room must be an S_ParentRoom")
	
	print("Tower Generation Completed. Seed: ", _seed_array)

func _decide_room_type(is_first: bool) -> String:
	if is_first:
		return "default"
	
	# Safe Room Logic (Priority)
	if _fight_count >= min_fight_rooms:
		if _fight_count >= max_fight_rooms or randf() > 0.5:
			return "safe"
	
	# Fight Room Logic
	if _non_fight_count >= min_non_fight_rooms:
		if _non_fight_count >= max_non_fight_rooms or randf() > 0.5:
			return "fight"
			
	return "default"

func _instantiate_valid_room(type: String) -> S_ParentRoom:
	var pool: Array[PackedScene] = []
	match type:
		"default": pool = default_rooms
		"safe": pool = safe_rooms
		"fight": pool = fight_rooms
	
	if pool.is_empty():
		return null
		
	# Filter by size matching previous exit_size
	var valid_pool: Array[PackedScene] = []
	for scene_resource in pool:
		var instance = scene_resource.instantiate()
		if instance is S_ParentRoom:
			if instance.entry_size == _previous_exit_size:
				valid_pool.append(scene_resource)
		instance.queue_free()
	
	if valid_pool.is_empty():
		return null

	# Exclude the same scene as the previous room (avoid consecutive duplicates)
	var filtered_pool: Array[PackedScene] = valid_pool.filter(
		func(s): return s != _previous_room_scene
	)
	# Fall back to the full valid_pool if all options are the same scene
	if filtered_pool.is_empty():
		filtered_pool = valid_pool
	
	var selected_scene = filtered_pool.pick_random()
	_previous_room_scene = selected_scene
	return selected_scene.instantiate() as S_ParentRoom

func _place_room(room: S_ParentRoom):
	# Align entry_node of room to _previous_exit_node
	var entry_pos = room.entry_node.position
	
	# Calculate position relative to the generator to avoid snapping at (0,0)
	var target_pos = to_local(_previous_exit_node.global_position)
	room.position = target_pos - entry_pos
	
	add_child(room)
	
	_previous_exit_node = room.exit_node
	_previous_exit_size = room.exit_size

func _update_counters(room: S_ParentRoom):
	if room is SafeRoom:
		_fight_count = 0
		_non_fight_count += 1
	elif room is FightRoom:
		_fight_count += 1
		_non_fight_count = 0
	else:
		_non_fight_count += 1
		# Note: if safe/fight are not possible, we spawn default, which counts as non-fight
