extends S_ParentRoom
class_name BossRoom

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
	
	if body.name == "Player":
		call_deferred("_start_battle")

func _start_battle() -> void:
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
	print("[BossRoom] Boss vaincu ! Combat de Boss terminé.")
	AudioManager.play_sfx("victory")
	
	# Attente de 1.5 seconde avant de lancer l'écran de fin
	await get_tree().create_timer(1.5).timeout
	
	# Lance l'écran de démo finish via l'autoload
	if has_node("/root/DemoFinish"):
		get_node("/root/DemoFinish").play_demo_finish()
	else:
		push_error("Autoload DemoFinish non trouvé !")
