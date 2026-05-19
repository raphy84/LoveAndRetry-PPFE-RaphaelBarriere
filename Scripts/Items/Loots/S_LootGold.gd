extends CharacterBody2D

@export var stats: PlayerStats
@export var gold_amount: int = 10
@export var speed: float = 300.0
@export var acceleration: float = 800.0

@onready var detection_area: Area2D = $DetectionArea
@onready var pickup_area: Area2D = $PickupArea

var player: Node2D = null
var following: bool = false

func _ready() -> void:
	detection_area.body_entered.connect(_on_detection_body_entered)
	pickup_area.body_entered.connect(_on_pickup_body_entered)
	if stats == null:
		# Fallback to load global resource if not set
		stats = load("res://Ressources/Entities/PlayerStats.tres")

func _on_detection_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		player = body
		following = true

func _on_pickup_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		_gain_gold()

func _gain_gold() -> void:
	if stats:
		stats.gain_gold(gold_amount)
		_spawn_numbers_effect()
		AudioManager.play_sfx("coin")
	queue_free()

func _spawn_numbers_effect() -> void:
	# Try to find the NumbersEffect system via the player's HealthSystem or similar
	if player and player.has_node("HealthSytem"):
		var health_system = player.get_node("HealthSytem")
		if health_system.has_method("get_numbers_effect"):
			var effect = health_system.get_numbers_effect()
			effect.play(gold_amount, global_position, "Gold")

@export var gravity: float = 980.0
@export var friction: float = 0.95

func _physics_process(delta: float) -> void:
	if following and player:
		var direction = (player.global_position - global_position).normalized()
		velocity = velocity.move_toward(direction * speed, acceleration * delta)
	else:
		# Simple physics when not following
		velocity.y += gravity * delta
		velocity.x *= friction
		
	move_and_slide()
