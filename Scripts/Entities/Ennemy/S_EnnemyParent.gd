extends CharacterBody2D
class_name Ennemy

@export var health_sytem: Node
@export var loot_count: int = 5
@export var gold_loot_scene: PackedScene = preload("res://Prefabs/Items/Loots/SC_LootGold.tscn")

@export var PERCENT_DAMAGE_BOUNCE: float = 0.2
@export var IMPACT_THRESHOLD: float = 200.0
@export_range(0.0, 1.0) var GROUND_CONTROL: float = 0.15
@export_range(0.0, 1.0) var AIR_CONTROL_X: float = 0.03
@export_range(0.0, 2.0) var AIR_CONTROL_Y: float = 0.01
@export var gravity: float = 980.0
@export var BUMP_STATE_DURATION: float = 2
@export var SOFT_BOUNCE_FORCE: float = 150.0
@export var BOUNCE_VELOCITY_THRESHOLD: float = 200.0

var last_free_velocity: Vector2 = Vector2.ZERO
var bounce_cooldown: float = 0.1
var bounce_timer: float = 0.0
var can_be_bumped: bool = false
var bump_timer: float = 0.0

func _ready() -> void:
	if health_sytem:
		health_sytem.died.connect(_on_died)
		health_sytem.gain_knockback.connect(_on_knockback_received)

func _physics_process(delta: float) -> void:
	# Gravité
	if not is_on_floor():
		velocity += Vector2(0.0, gravity) * delta

	# Cooldown du rebond
	if bounce_timer > 0:
		bounce_timer -= delta
	
	# Timer État Bumpable
	if bump_timer > 0:
		bump_timer -= delta
		if bump_timer <= 0:
			can_be_bumped = false

	# Stockage dernière vraie vitesse
	if not is_on_wall() and not is_on_floor() and not is_on_ceiling():
		last_free_velocity = velocity

	# Store velocity before move_and_slide for impact calculations
	var pre_move_velocity = velocity
	move_and_slide()

	# --- Rebond multi-surfaces (Mur, Sol, Plafond) ---
	if bounce_timer <= 0:
		var touched_surface: bool = false
		var is_floor_impact: bool = false
		var has_impact: bool = false
		var impact_speed: float = 0.0
		
		if is_on_wall():
			touched_surface = true
			impact_speed = abs(pre_move_velocity.x)
			if impact_speed >= 30:
				AudioManager.play_sfx("enemy_hit_wall")
			if can_be_bumped and impact_speed >= IMPACT_THRESHOLD/3:
				velocity.x = - pre_move_velocity.x * 0.8
				velocity.y = pre_move_velocity.y - 150
				has_impact = true
		elif is_on_floor() and pre_move_velocity.y > 0:
			touched_surface = true
			is_floor_impact = true
			impact_speed = abs(pre_move_velocity.y)
			if can_be_bumped and impact_speed >= IMPACT_THRESHOLD:
				velocity.y = - pre_move_velocity.y * 0.7
				has_impact = true
		elif is_on_ceiling() and pre_move_velocity.y < 0:
			touched_surface = true
			impact_speed = abs(pre_move_velocity.y)
			if can_be_bumped and impact_speed >= IMPACT_THRESHOLD/3:
				velocity.y = - pre_move_velocity.y * 0.7
				has_impact = true
				
		if has_impact:
			var percent = impact_speed * PERCENT_DAMAGE_BOUNCE / 5
			var dmg = health_sytem.max_health * (percent / 100)
			
			if is_floor_impact:
				dmg *= 0.5
				
			health_sytem.take_damage(max(1, dmg), 0, global_position, false, true)
			
			bounce_timer = bounce_cooldown
			# On rafraîchit le timer pour permettre d'autres rebonds
			bump_timer = BUMP_STATE_DURATION
		elif touched_surface:
			var can_soft_bounce = true
			if is_on_floor() and impact_speed < BOUNCE_VELOCITY_THRESHOLD:
				can_soft_bounce = false
			
			if can_soft_bounce and impact_speed >= 50:
				# Petit rebond (Soft Bounce) même hors état de bump, si vitesse d'impact suffisante
				if is_on_wall():
					velocity.x = - sign(pre_move_velocity.x) * SOFT_BOUNCE_FORCE
					velocity.y = pre_move_velocity.y - (SOFT_BOUNCE_FORCE * 0.5)
				elif is_on_floor() or is_on_ceiling():
					velocity.y = - sign(pre_move_velocity.y) * SOFT_BOUNCE_FORCE
					velocity.x = pre_move_velocity.x
				
				bounce_timer = bounce_cooldown
	
	# Contrôle au sol
	if is_on_floor():
		velocity.x = lerp(velocity.x, 0.0, GROUND_CONTROL)

	# Ralentissement aérien X
	if not is_on_floor():
		velocity.x = lerp(velocity.x, 0.0, AIR_CONTROL_X)

	# Ralentissement aérien Y (nouveau)
	if not is_on_floor():
		velocity.y = lerp(velocity.y, velocity.y * 0.98, AIR_CONTROL_Y)

	# move_and_slide() # retiré car appelé plus haut
	
func _on_knockback_received(_force: float) -> void:
	can_be_bumped = true
	bump_timer = BUMP_STATE_DURATION

func _on_died() -> void:
	var count = randi() % (loot_count + 1)
	var spawn_pos = global_position
	for i in range(count):
		call_deferred("_deferred_spawn_loot", spawn_pos)

func _deferred_spawn_loot(spawn_pos: Vector2) -> void:
	if gold_loot_scene == null:
		return
		
	var loot_inst = gold_loot_scene.instantiate()
	var scene_root = get_tree().current_scene
	if scene_root:
		loot_inst.global_position = spawn_pos
		scene_root.add_child(loot_inst)
		
		# Random gold value between 1 and 5
		if "gold_amount" in loot_inst:
			loot_inst.gold_amount = randi_range(1, 5)
		
		# Random propulsion
		if loot_inst is CharacterBody2D:
			var angle = randf_range(-PI, PI)
			var force = randf_range(150.0, 350.0)
			loot_inst.velocity = Vector2.RIGHT.rotated(angle) * force
