extends HBoxContainer

@export var animator: AnimationPlayer
@export var player: PlayerController

func _ready() -> void:
	player.jumped.connect(_on_jumped)
	player.jump_regained.connect(_on_jump_regained)

func _on_jumped() -> void:
	animator.play("Activate")

func _on_jump_regained() -> void:
	animator.play("Unlock")
