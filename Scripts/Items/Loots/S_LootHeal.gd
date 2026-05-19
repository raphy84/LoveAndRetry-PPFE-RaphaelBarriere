extends CharacterBody2D

@export var heal_amount: int = 10
@export var speed: float = 300.0
@export var acceleration: float = 800.0

@onready var detection_area: Area2D = $DetectionArea
@onready var pickup_area: Area2D = $PickupArea

var player: Node2D = null
var following: bool = false
var can_follow: bool = false
var can_pickup: bool = false

@export var pickup_delay: float = 0.5
@export var follow_delay: float = 0.8
@export var friction: float = 4.0

func _ready() -> void:
	detection_area.body_entered.connect(_on_detection_body_entered)
	pickup_area.body_entered.connect(_on_pickup_body_entered)
	
	await get_tree().create_timer(pickup_delay).timeout
	can_pickup = true
	
	# Check if player is already inside the pickup area
	for body in pickup_area.get_overlapping_bodies():
		if body.name == "Player":
			_gain_heal()
			return

	await get_tree().create_timer(follow_delay - pickup_delay).timeout
	can_follow = true
	
	# Check if player is already inside the detection area
	for body in detection_area.get_overlapping_bodies():
		if body.name == "Player":
			player = body
			following = true
			return

func _on_detection_body_entered(body: Node2D) -> void:
	if body.name == "Player" and can_follow:
		player = body
		following = true

func _on_pickup_body_entered(body: Node2D) -> void:
	if body.name == "Player" and can_pickup:
		_gain_heal()

func _gain_heal() -> void:
	if player and player.has_node("HealthSytem"):
		var health_system = player.get_node("HealthSytem")
		if health_system.has_method("take_health"):
			health_system.take_health(heal_amount, false)
			AudioManager.play_sfx("heal")
	queue_free()

func _physics_process(delta: float) -> void:
	if following and player:
		var direction = (player.global_position - global_position).normalized()
		velocity = velocity.move_toward(direction * speed, acceleration * delta)
	else:
		# Apply friction to initial propulsion
		velocity = velocity.lerp(Vector2.ZERO, friction * delta)
		
	move_and_slide()
