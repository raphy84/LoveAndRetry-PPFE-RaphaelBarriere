extends Node2D
class_name NumbersEffect

@export var Animator: AnimationPlayer
@export var Text: Label
@export var Self: Node2D

var InUse: bool = false

func _ready():
	Animator.animation_finished.connect(_on_animation_finished)

func _on_animation_finished(_anim_name: String) -> void:
	InUse = false

func play(value: int, world_position: Vector2, animation_name: String) -> void:
	InUse = true
	
	# Random distribution to avoid overlapping numbers
	var random_offset = Vector2(randf_range(-20, 20), randf_range(-20, 20))
	global_position = world_position + random_offset
	
	if animation_name == "Gold":
		Text.modulate = Color(1.0, 0.84, 0.0) # Golden yellow
		if value >= 0:
			Text.text = "+" + str(value)
		else:
			Text.text = str(value) # Negative numbers already have "-"
	elif animation_name == "Heal" or animation_name == "CriticalHeal":
		Text.modulate = Color.WHITE
		if value >= 0:
			Text.text = "+" + str(value)
		else:
			Text.text = str(value)
	else:
		Text.modulate = Color.WHITE # Reset to white for other animations (modulate is used in anims too though)
		Text.text = str(value)
	
	# Scaling logic: mapping value range [1, 100] to scale [0.1, 0.5]
	# This ensures all effects (damage, heal, gold) follow the same proportions.
	var value_abs = float(abs(value))
	var t: float = clamp((value_abs - 1.0) / (100.0 - 1.0), 0.0, 0.2)
	
	# We start at 0.1 (smaller as requested) and go up to 0.5 for a value of 100
	var scale_value: float = lerp(0.12, 0.5, t)
	Self.scale = Vector2.ONE * scale_value
	
	Animator.play(animation_name)
