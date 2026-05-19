extends WeaponParent

# --- References ---
@export_category("References")

@export var arrow_axe: Node2D
@export var weapon_axe: Node2D
@export var sprite_weapon: Sprite2D
@export var animation_weapon: AnimationPlayer
@export var attack_collision: CollisionShape2D
@export var resource: Resource
@export var _timer: Timer

# --- State ---
var PlayerSpeed: float
var RotateAvailable: bool = true
var AttackAvailable: bool = true
var ChargingAttack: bool = false
var slow_multiplier: float = 2.0
var _prev_global_position: Vector2 = Vector2.ZERO
var IsSelected: bool = false
var hit_enemies: Array = []
var has_jumped_this_attack: bool = false
var next_charge_play_time: float = 0.0
var charge_timer: float = 0.0
var charge_ting_played: bool = false

# --- Buffer / Coyote Attack ---
var attack_buffered: bool = false
var attack_held: bool = false
var in_cooldown: bool = false
var _cooldown_generation: int = 0

# --- Editable Datas ---
@export var knock_back_force: float = 200
@export var damage: float = 15.0
@export var attack_delay: float = 0.7
@export var attack_charge_delay: float = 1

@export_category("Visual Datas")
@export var follow_speed: float = 5

func _ready():
	_timer.timeout.connect(_on_timer_timeout)

func _physics_process(delta: float) -> void:
	update_inventory_status()

	if not IsSelected:
		arrow_axe.visible = false
		charge_timer = 0.0
		next_charge_play_time = 0.0
		charge_ting_played = false
		return

	if ChargingAttack:
		charge_timer += delta
		if charge_timer >= attack_charge_delay:
			if not charge_ting_played:
				charge_ting_played = true
		elif charge_timer >= 0.15:
			if not charge_ting_played:
				var current_time = Time.get_ticks_msec()
				if current_time >= next_charge_play_time:
					var progress = clamp((charge_timer - 0.15) / (attack_charge_delay - 0.15), 0.0, 1.0)
					var vol = lerp(-25.0, -10.0, progress)
					AudioManager.play_sfx("axe_charge", vol)
					next_charge_play_time = current_time + 140
	else:
		charge_timer = 0.0
		next_charge_play_time = 0.0
		charge_ting_played = false

	if ChargingAttack == true and RotateAvailable == false:
		var dir: Vector2 = player.get_aim_position() - weapon_axe.global_position
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT

		var angle_deg: float = rad_to_deg(Vector2.RIGHT.angle_to(dir))
		var should_flip_h: bool = dir.x < 0
		sprite_weapon.flip_h = should_flip_h
		sprite_weapon.rotation_degrees = 0

		if should_flip_h:
			weapon_axe.rotation_degrees = angle_deg + 180
		else:
			weapon_axe.rotation_degrees = angle_deg

		if sprite_weapon.flip_h == true:
			attack_collision.position.x = -20
		else:
			attack_collision.position.x = 20

	elif ChargingAttack == false and RotateAvailable == true:
		sprite_weapon.flip_v = false
		weapon_axe.rotation_degrees = 0
		sprite_weapon.flip_h = (global_position.x - _prev_global_position.x) < 0
		_prev_global_position = global_position

	global_position = global_position.lerp(player.global_position, follow_speed * delta)

	arrow_axe.visible = AttackAvailable
	arrow_axe.look_at(player.get_aim_position())

	if not inventory_open and in_cooldown:
		attack_held = Input.is_action_pressed("Attack")

	if Input.is_action_just_pressed("Attack") and not inventory_open:
		if AttackAvailable:
			_start_charge()
		else:
			if in_cooldown:
				attack_buffered = true

	if Input.is_action_just_released("Attack") and not inventory_open:
		attack_buffered = false
		attack_held = false

		if ChargingAttack == true:
			ChargingAttack = false
			OnReleasedAttack()

func _start_charge() -> void:
	OnPressedAttack()
	RotateAvailable = false
	ChargingAttack = true
	AttackAvailable = false

func OnPressedAttack():
	_timer.stop()
	charge_timer = 0.0
	follow_speed = follow_speed * 4
	arrow_axe.look_at(player.get_aim_position())
	animation_weapon.play("Charge")
	charge_start.emit()

func OnReleasedAttack():
	follow_speed = follow_speed / 4
	animation_weapon.play("Attack")
	AudioManager.play_sfx("shoot")
	charge_timer = 0.0
	charge_ting_played = false
	hit_enemies.clear()
	has_jumped_this_attack = false
	charge_end.emit()
	attack.emit()
	_cooldown_attack()
	_timer.wait_time = 0.6
	_timer.one_shot = true
	_timer.start()

func _on_timer_timeout():
	animation_weapon.play("Idle")
	RotateAvailable = true

func _cooldown_attack():
	_cooldown_generation += 1
	var my_generation: int = _cooldown_generation

	var final_delay: float = attack_delay - (resource.courage / 300.0) * (attack_delay - 0.15)
	final_delay = max(final_delay, 0.15)

	attack_held = false
	attack_buffered = false
	in_cooldown = true

	await get_tree().create_timer(final_delay).timeout

	if my_generation != _cooldown_generation:
		return

	in_cooldown = false
	AttackAvailable = true
	cooldown_finich.emit()

	if attack_held and not inventory_open:
		attack_buffered = false
		_start_charge()
	elif attack_buffered and not inventory_open:
		attack_buffered = false
		_start_charge()

func _on_damage_area_body_entered(body: Node2D) -> void:
	if body in hit_enemies:
		return

	var has_hit_damageable = false
	if body.has_method("take_damage"):
		hit_enemies.append(body)
		Attack_Effect(body)
		has_hit_damageable = true
	else:
		for child in body.get_children():
			if child in hit_enemies:
				continue
			if child.has_method("take_damage"):
				hit_enemies.append(child)
				Attack_Effect(child)
				has_hit_damageable = true

	if not has_hit_damageable:
		if body is StaticBody2D or body is AnimatableBody2D:
			AudioManager.play_sfx("hit_wall")

func Attack_Effect(body: Node2D):
	var final_damage: float = ceil(damage * (1 + resource.charisma * 0.01))
	var final_knock_back: float = ceil(knock_back_force * (1 + resource.desire * 0.01))
	body.take_damage(final_damage, final_knock_back, global_position, false)
	AudioManager.play_sfx("hit_enemy")
	touch_enemy.emit()
	player.restore_jump()

	if has_jumped_this_attack == false:
		has_jumped_this_attack = true
		var mouse_pos = player.get_aim_position()
		var dir = (player.global_position - mouse_pos).normalized()
		var final_launch: float
		if resource.desire > 250:
			final_launch = 400
		else:
			final_launch = ceil(200 * (1 + resource.desire * 0.004))
		player.velocity = dir * 200
		player.velocity = Vector2(player.velocity.x, -final_launch)

		Engine.time_scale = 0.2
		await get_tree().create_timer(0.1).timeout
		Engine.time_scale = 1

func Select():
	IsSelected = true
