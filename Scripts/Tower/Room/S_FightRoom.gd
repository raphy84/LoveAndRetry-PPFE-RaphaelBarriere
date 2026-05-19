extends S_ParentRoom
class_name FightRoom

@export_group("Wave Settings")
@export var min_waves: int = 1
@export var max_waves: int = 3
@export var min_spawners_per_wave: int = 1
@export var max_spawners_per_wave: int = 3
@export var spawn_cooldown: float = 2.0

@export_group("References")
@export var monster_spawners: Array[S_MonsterSpawner] = []
@export var blocker_wall_collision: CollisionShape2D
@export var camera_lock_height_offset: float = -150.0
@export var heal_loot_scene: PackedScene = preload("res://Prefabs/Items/Loots/SC_LootHeal.tscn")
@export var monster_stats: PlayerStats = preload("res://Ressources/Entities/MonstersStats.tres")

var _wave_num: int = 0
var _total_waves_count: int = 0
var _current_enemies: Array[Node2D] = []
var _is_battle_active: bool = false
var _camera: Camera2D = null
var _battle_completed: bool = false

func _ready() -> void:
	if blocker_wall_collision:
		blocker_wall_collision.set_deferred("disabled", true)

func _process(_delta: float) -> void:
	if not _is_battle_active:
		return
	
	# Clean up dead enemies from the tracking list
	var i = _current_enemies.size() - 1
	while i >= 0:
		if not is_instance_valid(_current_enemies[i]) or _current_enemies[i].is_queued_for_deletion():
			_current_enemies.remove_at(i)
		i -= 1
	
	# If wave is cleared and we have more waves, start next one after delay
	if _current_enemies.is_empty() and _wave_num > 0:
		print("Wave cleared! Remaining waves: ", _wave_num - 1)
		_wave_num -= 1
		if _wave_num > 0:
			_is_battle_active = false # Pause tracking while waiting
			await get_tree().create_timer(spawn_cooldown).timeout
			_is_battle_active = true
			_spawn_wave()
		else:
			print("All waves cleared. Ending battle...")
			_end_battle()

func _on_player_entered(body: Node2D) -> void:
	if _battle_completed or _is_battle_active or _wave_num > 0:
		return
	
	# Assuming PlayerController or similar class/group
	if body.name == "Player":
		call_deferred("_start_battle")

func _start_battle() -> void:
	# Spawning logic: at progression 0, always min value. At progression 100, full random range [min, max].
	var weight = progression / 100.0
	_wave_num = int(round(lerp(float(min_waves), float(max_waves), randf() * weight)))
	_total_waves_count = _wave_num
	_is_battle_active = true
	
	# Lock camera
	_camera = get_viewport().get_camera_2d()
	if _camera and _camera.has_method("lock_camera"):
		_camera.lock_camera(global_position.y + camera_lock_height_offset)
	
	# Activate wall
	if blocker_wall_collision:
		blocker_wall_collision.set_deferred("disabled", false)
	
	_spawn_wave()

func _spawn_wave() -> void:
	if monster_spawners.is_empty():
		_end_battle()
		return
	
	var weight = progression / 100.0
	# Number of spawners follows the same logic: scales from minimum to full random range
	var count = int(round(lerp(float(min_spawners_per_wave), float(min(max_spawners_per_wave, monster_spawners.size())), randf() * weight)))
	var available_spawners = monster_spawners.duplicate()
	available_spawners.shuffle()
	
	for i in range(count):
		if available_spawners[i]:
			var enemy = available_spawners[i].spawn_random_monster()
			if enemy:
				_current_enemies.append(enemy)

func _end_battle() -> void:
	if _battle_completed or not _is_battle_active: # Prevent double calls
		return
	
	monster_stats.charisma = monster_stats.charisma + 10
	monster_stats.courage = monster_stats.courage + 10
	monster_stats.desire = monster_stats.desire + 10
	monster_stats.ego = monster_stats.ego + 10
	monster_stats.luck = monster_stats.luck + 10
	
	_is_battle_active = false
	_battle_completed = true
	print("[FightRoom] Combat terminé. Nombre total de vagues: ", _total_waves_count)
	AudioManager.play_sfx("fight_room_clear")
	
	# Reward phase: Spawn health loots from the ceiling
	if heal_loot_scene:
		var min_loot = int(_total_waves_count * 1.5)
		var max_loot = int(_total_waves_count * 3.0)
		var loot_count = randi_range(min_loot, max_loot)
		print("[FightRoom] Spawn de ", loot_count, " objets de soin.")
		
		var ceiling_y = global_position.y - 300.0
		var min_x = -250.0
		var max_x = 250.0
		
		if blocker_wall_collision:
			ceiling_y = blocker_wall_collision.global_position.y
		
		for i in range(loot_count):
			_spawn_deferred_loot(ceiling_y, min_x, max_x)
	else:
		print("[FightRoom] ERREUR: heal_loot_scene n'est pas assigné!")

	# Wait 2 seconds before opening
	print("[FightRoom] Attente de 2 secondes...")
	await get_tree().create_timer(2.0).timeout
	
	# Unlock camera
	var cam = get_viewport().get_camera_2d()
	if cam and cam.has_method("unlock_camera"):
		print("[FightRoom] Déblocage de la caméra.")
		cam.unlock_camera()
	else:
		print("[FightRoom] Avertissement: Caméra non trouvée ou méthode unlock_camera manquante.")
	
	# Deactivate wall
	if blocker_wall_collision:
		print("[FightRoom] Ouverture de la barrière.")
		blocker_wall_collision.set_deferred("disabled", true)
	
	print("[FightRoom] Salle débloquée avec succès.")

func _spawn_deferred_loot(ceiling_y: float, min_x: float, max_x: float) -> void:
	var loot_inst = heal_loot_scene.instantiate()
	# Use the current scene as parent for independent physics
	var scene_root = get_tree().current_scene
	if scene_root:
		var spawn_x = global_position.x + randf_range(min_x, max_x)
		loot_inst.global_position = Vector2(spawn_x, ceiling_y)
		scene_root.add_child(loot_inst)
	
	if loot_inst is CharacterBody2D:
		loot_inst.velocity = Vector2(randf_range(-100, 100), randf_range(150, 300))
