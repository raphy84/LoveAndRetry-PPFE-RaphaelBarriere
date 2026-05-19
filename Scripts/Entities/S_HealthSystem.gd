extends Node2D
class_name HealthSystem

# --- References ---
@export_category("References")
@export var body: Node2D
@export var resource: Resource
@export var if_monster_player_resource: Resource = preload("res://Ressources/Entities/PlayerStats.tres")
@export var numbers_effect: PackedScene
@export var sprite: Sprite2D  # ← Ajoute ça
@export var ExtendCamera: Node # Utilisé uniquement pour le player

# --- Editable Datas ---
@export_category("Default Datas")
@export var base_health: int = 300
var max_health: int = 0
var current_health: int = 0
@export var rest_time: float = 0.5 # Temps d'invulnérabilité après un dégât (en secondes)
@export var knockback_force: float = 300.0 # Force du knockback

@export var invincible: bool = false # ✅ Ignore tous les dégâts
@export var is_static: bool = false # ✅ Si true, pas de knockback appliqué

# --- State ---
var can_take_damage: bool = true
var rest_timer: float = 0.0

# --- Signals ---
signal gain_damage
signal gain_knockback(force: float)
signal gain_health
signal died
signal pre_death(hs: HealthSystem)

func _ready() -> void:
	# --- Set Statistics ---
	max_health = ceil(base_health * (1 + resource.ego * 0.01))
	current_health = max_health
	
	# --- Exterior Signals ---
	
	resource.new_stats.connect(modify_datas)
	
	if body == null:
		body = get_parent()
	current_health = clamp(current_health, 0, max_health)

func _process(delta: float) -> void:
	if not can_take_damage:
		rest_timer -= delta
		if rest_timer <= 0:
			can_take_damage = true

func modify_datas() -> void:
	var percent_health: float = (float(current_health) / float(max_health)) * 100.0
	max_health = ceil(base_health * (1 + resource.ego * 0.01))
	current_health = ceil((percent_health / 100) * max_health)
	gain_health.emit()

# --- Fonction pour subir des dégâts ---
func take_damage(damage: int, knockback: float, damage_location: Vector2, critical: bool, ignore_invul: bool = false) -> void:
	# --- Vérifie si invincible ou encore en "rest_time" ---
	if invincible or (not can_take_damage and not ignore_invul):
		return
	
	var damage_final: int
	if body.name != "Player":
		if roll_chance(if_monster_player_resource.luck):
			damage_final = damage * 2
			critical = true
		else :
			damage_final = damage
		AudioManager.play_sfx("enemy_hurt")
	else:
		damage_final = damage
		if body.name == "Player":
			AudioManager.play_sfx("hurt")
			if ExtendCamera and ExtendCamera.has_method("apply_shake"):
				ExtendCamera.apply_shake()
	
	_flash_red()
	_hit_numbers(damage_final, critical, false)

	can_take_damage = false
	rest_timer = rest_time

	current_health -= damage_final
	
	# Dispatch damage events to player's inventory items for passive lifesteal/auras
	if body.name != "Player" and damage_final > 0 and is_inside_tree():
		var player = null
		var players = get_tree().get_nodes_in_group("Player")
		if not players.is_empty():
			player = players[0]
		else:
			player = get_tree().root.find_child("Player", true, false)
			
		if player:
			var inv = player.find_child("InventoryBackGround", true, false)
			if inv and "items" in inv:
				for item in inv.items:
					if is_instance_valid(item) and item.has_method("on_player_dealt_damage"):
						item.on_player_dealt_damage(damage_final)


	emit_signal("gain_damage")
	if knockback > 0:
		emit_signal("gain_knockback", knockback)

	# --- Knockback ---
	if not is_static and body and knockback > 0:
		var direction = (body.global_position - damage_location).normalized()
		if "velocity" in body: # Pour CharacterBody2D
			if body.name == "Player":
				body.velocity.x = direction.x * knockback
				body.velocity.y = - knockback
			else:
				body.velocity = direction * knockback
		elif body.has_method("apply_central_impulse"): # Pour RigidBody2D
			body.apply_central_impulse(direction * knockback_force)
		else:
			body.global_position += direction * 10 # Fallback simple

	# --- Si mort ---
	if current_health <= 0:
		emit_signal("pre_death", self)
		if current_health > 0:
			return
		die()

# --- Fonction pour récupérer de la vie ---
func take_health(health: int, critical: bool) -> void:
	var health_final: int

	if roll_chance(resource.luck):
		health_final = health * 2
		critical = true
		
	else :
		health_final = health

	current_health += health_final
	current_health = clamp(current_health, 0, max_health)
	_hit_numbers(health_final, critical, true)
	emit_signal("gain_health")

# --- Mort ---
func die() -> void:
	emit_signal("died")

	if body.name == "Player":
		AudioManager.play_sfx("death")
		AudioManager.sounds_muted = true
		call_deferred("_reload_scene")
	else:
		AudioManager.play_sfx("enemy_die")
		call_deferred("_kill")

func _kill() -> void:
	body.queue_free()

func _reload_scene() -> void:
	if is_inside_tree():
		Engine.time_scale = 1
		if has_node("/root/ScreenTransition"):
			get_node("/root/ScreenTransition").play_death_transition()
		else:
			get_tree().reload_current_scene()

func _hit_numbers(value: int, critical: bool, heal: bool):
	if invincible == false:
		var effect: NumbersEffect = get_numbers_effect()
		if effect == null:
			return
		if body.name != "Player":
			if heal == true:
				effect.play(value, body.global_position, "Heal")
			else:
				if critical == true:
					effect.play(value, body.global_position, "CriticalHit")
				else:
					effect.play(value, body.global_position, "Hit")
		else:
			if heal == true:
				if critical == true:
					effect.play(value, body.global_position, "CriticalHeal")
				else:
					effect.play(value, body.global_position, "Heal")
			else:
				effect.play(value, body.global_position, "PlayerHit")


func get_numbers_effect() -> NumbersEffect:
	if not is_inside_tree():
		return null
		
	var tree = get_tree()
	if tree == null or tree.current_scene == null:
		return null
		
	for child in tree.current_scene.get_children():
		if child is NumbersEffect and child.InUse == false:
			return child

	var effect := numbers_effect.instantiate() as NumbersEffect
	tree.current_scene.add_child(effect)
	return effect

func roll_chance(percent: float) -> bool:
	return randf() * 100.0 < percent
	
func _flash_red() -> void:
	if sprite == null or not is_inside_tree():
		return
	sprite.modulate = Color(1, 0.2, 0.2)
	await get_tree().create_timer(0.1).timeout
	if is_inside_tree():
		sprite.modulate = Color(1, 1, 1)
