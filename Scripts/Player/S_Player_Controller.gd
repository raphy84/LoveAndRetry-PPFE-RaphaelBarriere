extends CharacterBody2D
class_name PlayerController

# --- References ---
@export_category("References")
@export var health_sytem : Node2D
@export var player_resource: Resource

# --- Gravity ---
@export_category("Gravity")
@export var GRAVITY_MAX: float = 1000.0
@export var GRAVITY_MIN: float = 500.0
@export var GRAVITY_MULT: float = 1.0
@export var FAST_FALL_GRAVITY_MULT: float = 1.5
@export var DOWN_HOP_FORCE: float = 150.0

# --- Physics ---
@export_category("Physics")
@export var SPEED: float = 150.0
@export var AIR_ACCELERATION: float = 400.0
@export_range(0.0, 1.0) var GROUND_CONTROL: float = 0.15
@export var launch_force: float = 350.0

@export var PERCENT_DAMAGE_BOUNCE: float = 0.2
@export var IMPACT_THRESHOLD: float = 500.0
@export var BUMP_STATE_DURATION: float = 0.5

# --- Wall Slide ---
@export_category("Wall Slide")
@export var WALL_SLIDE_SPEED: float = 80.0
@export var WALL_SLIDE_GRAVITY: float = 100.0
@export var WALL_HANG_TIME: float = 0.3
@export var WALL_KICKOFF_FORCE: float = 350.0

# --- State ---
var weapon_equipe: WeaponParent:
	set(value):
		weapon_equipe = value
		weapon_equipped.emit(weapon_equipe)
		
var using_gamepad: bool = false
var joy_aim: Vector2 = Vector2.RIGHT
var direction: float = 0.0
var last_free_velocity: Vector2 = Vector2.ZERO
var bounce_cooldown: float = 0.1
var bounce_timer: float = 0.0
var slow_fall_time := 0.0
var wall_grace_timer: float = 0.0
var last_wall_normal_x: float = 0.0
var last_frame_velocity: Vector2 = Vector2.ZERO
var current_wall_hang_time: float = 0.0
var is_wall_sticking: bool = false
var can_be_bumped: bool = false
var bump_timer: float = 0.0
var wall_jump_reset_timer: float = 0.0

# --- Jump State ---
var jump_available: bool = true
signal jumped
signal jump_regained
signal weapon_equipped(weapon: WeaponParent)

func _ready() -> void:
	AudioManager.sounds_muted = false
	if health_sytem:
		health_sytem.connect("gain_knockback", _on_knockback_received)

func _input(event: InputEvent) -> void:
	if inventory_manager and inventory_manager.is_open:
		# Block mouse and typical combat inputs when menu is open
		if event is InputEventMouseButton or event is InputEventMouseMotion or event.is_action("Attack"):
			get_viewport().set_input_as_handled()
			return

	if event is InputEventJoypadMotion or event is InputEventJoypadButton:
		if not using_gamepad:
			using_gamepad = true
			Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN)
	elif event is InputEventMouseMotion or event is InputEventMouseButton:
		if using_gamepad:
			using_gamepad = false
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func get_aim_position() -> Vector2:
	if using_gamepad:
		return global_position + joy_aim * 100.0
	else:
		return get_global_mouse_position()

@onready var inventory_manager = $CanvasLayer/Parent/InventoryBackGround

func _physics_process(delta: float) -> void:
	var was_on_floor = is_on_floor()
	var was_wall_sticking = is_wall_sticking

	if using_gamepad:
		var raw_aim = Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if raw_aim.length_squared() > 0.04:
			joy_aim = raw_aim.normalized()
			
	var inventory_open = inventory_manager and inventory_manager.is_open
	var raw_input_dir := 0.0 if inventory_open else Input.get_axis("Move_Left", "Move_Right")
	var input_dir: float = sign(raw_input_dir)

	if not inventory_open and Input.is_action_just_pressed("Jump") and jump_available:
		perform_jump()

	var pushed_by_jump = false
	if abs(velocity.x - last_frame_velocity.x) > 200 or abs(velocity.y - last_frame_velocity.y) > 200:
		pushed_by_jump = true

	var touching_real_wall = _is_touching_real_wall()
	if touching_real_wall and (not is_on_floor() or velocity.y < 0):
		if wall_grace_timer <= 0:
			current_wall_hang_time = WALL_HANG_TIME
			
		wall_grace_timer = 0.15
		if get_wall_normal().x != 0:
			last_wall_normal_x = get_wall_normal().x
		
		if velocity.y >= 0 and not pushed_by_jump and not is_on_floor():
			is_wall_sticking = true
	elif wall_grace_timer > 0:
		wall_grace_timer -= delta
		if wall_grace_timer <= 0:
			is_wall_sticking = false
	else:
		is_wall_sticking = false
		
	if is_wall_sticking and input_dir == sign(last_wall_normal_x) and input_dir != 0:
		is_wall_sticking = false
		wall_grace_timer = 0.0

	if pushed_by_jump and wall_grace_timer > 0:
		var push_away_speed = max(abs(velocity.x), WALL_KICKOFF_FORCE)
		velocity.x = last_wall_normal_x * push_away_speed
		wall_grace_timer = 0.0
		is_wall_sticking = false
	
	if bounce_timer > 0:
		bounce_timer -= delta
	
	if bump_timer > 0:
		bump_timer -= delta
		if bump_timer <= 0:
			can_be_bumped = false
	
	if not is_on_floor():
		if is_wall_sticking and velocity.y >= 0:
			if current_wall_hang_time > 0:
				current_wall_hang_time -= delta
				velocity.y = 0.0
			else:
				velocity.y += WALL_SLIDE_GRAVITY * delta
				velocity.y = min(velocity.y, WALL_SLIDE_SPEED)
		elif wall_grace_timer > 0 and velocity.y > 0:
			velocity.y += WALL_SLIDE_GRAVITY * delta
			velocity.y = min(velocity.y, WALL_SLIDE_SPEED)
		else:
			var gravity_factor = clamp(abs(velocity.y) / 300.0, 0.0, 1.0)
			var dynamic_gravity = lerp(GRAVITY_MIN, GRAVITY_MAX, gravity_factor)
			
			if Input.is_action_pressed("Down"):
				dynamic_gravity *= FAST_FALL_GRAVITY_MULT
				
			velocity.y += dynamic_gravity * delta
	else:
		if velocity.y > 0:
			velocity.y = 0.0
		if not jump_available and velocity.y >= 0:
			jump_available = true
			jump_regained.emit()
		
		is_wall_sticking = false
		wall_grace_timer = 0.0

	if wall_jump_reset_timer > 0:
		wall_jump_reset_timer -= delta

	if _is_touching_real_wall() and not jump_available and wall_jump_reset_timer <= 0:
		jump_available = true
		jump_regained.emit()

	if not touching_real_wall:
		last_free_velocity = velocity

	if is_wall_sticking:
		velocity.x = -last_wall_normal_x * 10.0
	elif input_dir != 0:
		if can_be_bumped and not is_on_floor():
			pass
		else:
			var target_speed = input_dir * SPEED
			if is_on_floor():
				velocity.x = lerp(velocity.x, target_speed, GROUND_CONTROL)
			else:
				if sign(velocity.x) == input_dir and abs(velocity.x) >= SPEED:
					pass
				else:
					velocity.x += input_dir * AIR_ACCELERATION * delta
					if sign(velocity.x) == input_dir and abs(velocity.x) > SPEED:
						velocity.x = input_dir * SPEED
	else:
		if is_on_floor():
			velocity.x = lerp(velocity.x, 0.0, GROUND_CONTROL)

	if abs(velocity.x) > 0.1:
		direction = sign(velocity.x)

	var pre_move_velocity = velocity
	move_and_slide()
	last_frame_velocity = velocity
	
	if can_be_bumped and bounce_timer <= 0:
		var is_impact_wall = _is_touching_real_wall()
		var _touched_surface: bool = false
		var is_floor_impact: bool = false
		var has_impact: bool = false
		var impact_speed: float = 0.0
		
		if is_impact_wall:
			_touched_surface = true
			impact_speed = abs(pre_move_velocity.x)
			if impact_speed >= IMPACT_THRESHOLD:
				velocity.x = -pre_move_velocity.x * 0.8
				velocity.y = pre_move_velocity.y - 150 
				has_impact = true
		elif is_on_floor() and pre_move_velocity.y > 0:
			is_floor_impact = true
			impact_speed = abs(pre_move_velocity.y)
			if impact_speed >= IMPACT_THRESHOLD:
				velocity.y = -pre_move_velocity.y * 0.7
				has_impact = true
		elif is_on_ceiling() and pre_move_velocity.y < 0:
			impact_speed = abs(pre_move_velocity.y)
			if impact_speed >= IMPACT_THRESHOLD:
				velocity.y = -pre_move_velocity.y * 0.7
				has_impact = true
				
		if has_impact:
			var percent = impact_speed * PERCENT_DAMAGE_BOUNCE / 5
			var dmg = health_sytem.max_health * (percent / 100)
			
			if is_floor_impact:
				dmg *= 0.5
				
			health_sytem.take_damage(max(1, dmg), 0, global_position, false, true)
			
			bounce_timer = bounce_cooldown
			Engine.time_scale = 0.2
			await get_tree().create_timer(0.02).timeout
			Engine.time_scale = 1
	
	if not was_on_floor and is_on_floor():
		AudioManager.play_sfx("land")
	if not was_wall_sticking and is_wall_sticking:
		AudioManager.play_sfx("wall_slide")

	if not inventory_open and Input.is_action_just_pressed("Down") and is_on_floor():
		velocity.y = -DOWN_HOP_FORCE
		set_collision_mask_value(12, false)
		AudioManager.play_sfx("down_hop")
		await get_tree().create_timer(0.5).timeout
		set_collision_mask_value(12, true)

func perform_jump() -> void:
	if _is_touching_real_wall():
		wall_jump_reset_timer = 0.1
	
	jump_available = false
	Engine.time_scale = 1
	jumped.emit()
	AudioManager.play_sfx("jump")

	velocity.x = velocity.x / 2
	velocity.y = -launch_force
	is_wall_sticking = false

func restore_jump() -> void:
	if not jump_available:
		jump_available = true
		jump_regained.emit()

func _on_knockback_received(_force: float) -> void:
	can_be_bumped = true
	bump_timer = BUMP_STATE_DURATION

func _is_touching_real_wall() -> bool:
	if not is_on_wall():
		return false
	
	for i in get_slide_collision_count():
		var collision := get_slide_collision(i)
		var collider := collision.get_collider()
		
		if collider is Node2D:
			if (collider.collision_layer & (1 << 11)) == 0: 
				return true
	
	return false
