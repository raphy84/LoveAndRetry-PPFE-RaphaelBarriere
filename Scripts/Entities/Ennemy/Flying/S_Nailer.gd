extends Ennemy

@export var animator: AnimationPlayer
@export var sprite: Sprite2D

# --- Attaque ---
@export_category("Attack")
@export var attack_cooldown: float = 3.0
@export var attack_charge_time: float = 0.8
@export var dash_time: float = 0.6
@export var dash_speed: float = 400.0
@export var stun_time: float = 1.0
@export var contact_damage: int = 10
@export var contact_knockback: float = 300.0
var attack_timer: float = 0.0
var is_attacking: bool = false
var is_charging: bool = false
var is_dashing: bool = false
var dash_timer: float = 0.0
var charge_timer: float = 0.0
var stun_timer: float = 0.0
var hit_targets: Array = []

@export_category("References")
var player: Node2D
@export var health_systheme: Node2D
@export var resource: PlayerStats
@export var attack_zone: Area2D

@export_category("Movements")
@export var base_speed: float = 100.0
@export var speed_variation: float = 30.0
@export var circle_radius: float = 200.0
@export var change_direction_time: float = 1.5
@export var pause_time_min: float = 0.5
@export var pause_time_max: float = 1.5
@export var float_amplitude: float = 15.0
@export var float_speed: float = 2.0
@export var min_height_above_player: float = 80.0
@export var acceleration: float = 3.0
@export var deceleration: float = 4.0

var move_direction: Vector2 = Vector2.ZERO
var current_speed: float = 0.0
var target_speed: float = 0.0
var direction_timer: float = 0.0
var pause_timer: float = 0.0
var is_paused: bool = false
var float_timer: float = 0.0
var movement_disabled_timer: float = 0.0

# --- État d'attaque ---
var dash_direction: Vector2 = Vector2.ZERO
var dash_hit_stun_timer: float = 0.0
var is_dash_stunned: bool = false
var wall_stuck_position: Vector2 = Vector2.ZERO
var attack_anim_triggered: bool = false

# --- Transition vers idle ---
var is_returning_to_idle: bool = false

func _ready() -> void:
	super._ready()
	health_systheme.gain_damage.connect(take_damages)
	if attack_zone:
		attack_zone.monitoring = false
	if animator:
		animator.play("Idle")
		animator.animation_finished.connect(_on_animation_finished)

func _update_rotation(angle: float) -> void:
	rotation = angle
	if sprite:
		sprite.flip_v = (cos(angle) < 0)

func _on_animation_finished(anim_name: String) -> void:
	if anim_name == "AttackPose" and is_returning_to_idle:
		is_returning_to_idle = false
		_update_rotation(0.0)
		if animator:
			animator.play("Idle")

func _has_line_of_sight() -> bool:
	if player == null:
		return false
	var space_state = get_world_2d().direct_space_state
	var query = PhysicsRayQueryParameters2D.create(global_position, player.global_position)
	query.exclude = [ self ]
	query.collision_mask = (1 << 10) | (1 << 11)
	var result = space_state.intersect_ray(query)
	return result.is_empty()

func _process(delta: float) -> void:
	if player == null:
		return

	if movement_disabled_timer > 0.0:
		movement_disabled_timer -= delta
		return

	# Stun après collision sur mur pendant le dash
	if is_dash_stunned:
		global_position = wall_stuck_position
		velocity = Vector2.ZERO
		dash_hit_stun_timer -= delta
		if dash_hit_stun_timer <= 0.0:
			is_dash_stunned = false
			_play_attack_pose_reverse()
			_reset_routine()
		return

	float_timer += delta

	# Phase charge
	if is_charging:
		var look_direction = player.global_position - global_position
		if look_direction.length() > 0.1:
			_update_rotation(look_direction.angle())

		charge_timer -= delta

		if not attack_anim_triggered and charge_timer <= 0.2:
			attack_anim_triggered = true
			if animator:
				animator.play("Attack")

		if charge_timer <= 0.0:
			is_charging = false
			is_dashing = true
			dash_timer = dash_time
			dash_direction = (player.global_position - global_position).normalized()
			# Désactive mask 12 et 15 au départ : traverse tout
			set_collision_mask_value(12, false)
			set_collision_mask_value(15, false)
			if attack_zone:
				hit_targets.clear()
				attack_zone.monitoring = true
		return

	# Phase dash
	if is_dashing:
		dash_timer -= delta
		velocity = dash_direction * dash_speed

		# Après 0.2 sec : réactive mask 12 → détecte les murs layer 12
		if dash_timer <= dash_time - 0.05:
			set_collision_mask_value(12, true)

		move_and_slide()

		# Détection mur layer 12 via get_slide_collision (après 0.2 sec)
		if dash_timer <= dash_time - 0.05 and get_slide_collision_count() > 0:
			var collision = get_slide_collision(0)
			var collider = collision.get_collider()
			if collider != player and not collider.is_in_group("Player"):
				_hit_wall()
				return

		if dash_timer <= 0.0:
			_end_dash()
		return

	# Cooldown avant prochaine attaque
	attack_timer -= delta
	if attack_timer <= 0.0:
		if _has_line_of_sight():
			attack_timer = attack_cooldown
			_start_charge()
			return
		else:
			attack_timer = 0.0

	# Routine de déplacement -> Idle uniquement si pas en transition
	if not is_returning_to_idle:
		if animator and animator.current_animation != "Idle":
			animator.play("Idle")
		_update_rotation(0.0)

	# Gestion pause
	if is_paused:
		pause_timer -= delta
		target_speed = 0.0
		if pause_timer <= 0:
			is_paused = false
			direction_timer = change_direction_time
			_choose_new_direction()
	else:
		direction_timer -= delta
		if direction_timer <= 0:
			is_paused = true
			pause_timer = randf_range(pause_time_min, pause_time_max)

	# Accélération / décélération progressive
	if target_speed > current_speed:
		current_speed = lerp(current_speed, target_speed, acceleration * delta)
	else:
		current_speed = lerp(current_speed, target_speed, deceleration * delta)
	velocity = move_direction * current_speed
	move_and_slide()

	# Flottement vertical constant
	var float_offset = sin(float_timer * float_speed) * float_amplitude * delta
	global_position.y += float_offset

func _hit_wall() -> void:
	is_dashing = false
	set_collision_mask_value(12, false)
	set_collision_mask_value(15, true)
	if attack_zone:
		attack_zone.set_deferred("monitoring", false)
	health_systheme.invincible = false
	velocity = Vector2.ZERO
	wall_stuck_position = global_position
	is_dash_stunned = true
	dash_hit_stun_timer = stun_time
	AudioManager.play_sfx("nailer_impact")
	if animator:
		animator.play_backwards("Attack")

func _end_dash() -> void:
	is_dashing = false
	set_collision_mask_value(12, false)
	set_collision_mask_value(15, true)
	if attack_zone:
		attack_zone.set_deferred("monitoring", false)
	health_systheme.invincible = false
	_play_attack_pose_reverse()
	_reset_routine()

func _play_attack_pose_reverse() -> void:
	is_returning_to_idle = true
	if animator:
		animator.play_backwards("AttackPose")

func _start_charge() -> void:
	is_charging = true
	is_attacking = true
	charge_timer = attack_charge_time
	attack_anim_triggered = false
	target_speed = 0.0
	current_speed = 0.0
	velocity = Vector2.ZERO
	health_systheme.invincible = true
	AudioManager.play_sfx("nailer_charge")
	if animator:
		animator.play("AttackPose")

func _reset_routine() -> void:
	is_attacking = false
	is_paused = false
	direction_timer = change_direction_time
	attack_timer = attack_cooldown
	_choose_new_direction()

func _choose_new_direction() -> void:
	var angle = randf_range(PI, TAU)
	var offset = Vector2(cos(angle), sin(angle)) * circle_radius
	var target_pos = player.global_position + offset
	target_pos.y = min(target_pos.y, player.global_position.y - min_height_above_player)
	move_direction = (target_pos - global_position).normalized()
	target_speed = randf_range(
		base_speed - speed_variation,
		base_speed + speed_variation
	)

func take_damages():
	if is_dash_stunned:
		is_dash_stunned = false
		dash_hit_stun_timer = 0.0
		health_systheme.invincible = false
		_play_attack_pose_reverse()
		_reset_routine()
	if is_dashing:
		set_collision_mask_value(12, false)
		set_collision_mask_value(15, true)
	movement_disabled_timer = 1.0

func _on_area_2d_body_entered(body: Node2D) -> void:
	player = body

func _on_attack_zone_body_entered(body: Node2D) -> void:
	if body.has_method("take_damage"):
		if body not in hit_targets:
			hit_targets.append(body)
			Attack_Effect(body)
	else:
		for child in body.get_children():
			if child.has_method("take_damage"):
				if child not in hit_targets:
					hit_targets.append(child)
					Attack_Effect(child)
					return
		# Murs autres que layer 12 : détection via attack_zone comme avant
		if is_dashing:
			# Check if we hit the player or one of its components before assuming it is a wall
			if body.is_in_group("Player") or (body.get_parent() and body.get_parent().is_in_group("Player")):
				return
			_hit_wall()

func Attack_Effect(Target: Node2D) -> void:
	var final_damage: float = ceil(contact_damage * (1 + resource.charisma * 0.01))
	Target.take_damage(final_damage, contact_knockback, global_position, false)
