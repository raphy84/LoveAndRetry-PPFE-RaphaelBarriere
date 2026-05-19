extends Projectile
class_name Bullet

@export_category("References")
@export var Self: Node2D
@export var resource: Resource

@export_category("Damage")
@export var damage: float = 25.0
@export var knock_back: float = 150.0

@export_category("Modular Physics")
@export var speed: float = 600.0
@export var deceleration: float = 0.0  # Reduction in speed per second
@export var has_gravity: bool = false
@export var gravity_force: float = 300.0
@export var lifetime: float = 5.0
@export var pierces_enemies: bool = true

var velocity: Vector2 = Vector2.ZERO
var time_passed: float = 0.0

func _ready() -> void:
	if Self == null:
		Self = get_parent() if get_parent() is Node2D else self

func set_direction(dir: Vector2) -> void:
	velocity = dir.normalized() * speed
	if Self:
		Self.rotation = dir.angle()

func _physics_process(delta: float) -> void:
	time_passed += delta
	if time_passed >= lifetime:
		if is_instance_valid(Self):
			Self.queue_free()
		return
	
	# Apply deceleration
	if deceleration > 0:
		var current_speed = velocity.length()
		var new_speed = max(0.0, current_speed - deceleration * delta)
		velocity = velocity.normalized() * new_speed
	
	# Apply gravity
	if has_gravity:
		velocity.y += gravity_force * delta
		if Self:
			Self.rotation = velocity.angle()
	
	if Self:
		Self.global_position += velocity * delta

func _on_body_entered(body: Node2D) -> void:
	# Avoid hitting player or player components
	if body == null or body.name == "Player" or body.is_in_group("Player"):
		return
		
	# Check if we hit an enemy / damageable target
	var hit_enemy = false
	
	# Calculate scaled damage and knockback matching Cynics design
	var final_damage: float = damage
	var final_knockback: float = knock_back
	if resource:
		final_damage = ceil(damage * (1 + resource.charisma * 0.01))
		final_knockback = ceil(knock_back * (1 + resource.desire * 0.01))
	
	# Try directly calling take_damage on the body or its children
	if body.has_method("take_damage"):
		body.take_damage(final_damage, final_knockback, Self.global_position, false)
		hit_enemy = true
	else:
		for child in body.get_children():
			if child.has_method("take_damage"):
				child.take_damage(final_damage, final_knockback, Self.global_position, false)
				hit_enemy = true
				break
	
	# Projectile dissolution logic
	if not hit_enemy:
		# Since our mask is set to 3 (layers 1 & 2), anything that is NOT an enemy must be a wall!
		if is_instance_valid(Self):
			Self.queue_free()
	elif not pierces_enemies and hit_enemy:
		# Dissolves on enemy contact if piercing is disabled
		if is_instance_valid(Self):
			Self.queue_free()
