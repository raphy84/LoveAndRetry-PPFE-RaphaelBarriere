extends Node2D

# --- References ---
@export_category("References")
@export var player_controller : PlayerController
@export var animation_player : AnimationPlayer
@export var sprite : Sprite2D

var is_shifting = false

func _process(_delta):
	# flips the character
	if player_controller.direction == 1 and is_shifting == false:
		sprite.flip_h = false
	elif player_controller.direction == -1 and is_shifting == false:
		sprite.flip_h = true

	# plays the walk animation
	if is_shifting == false:
		if player_controller.is_on_wall() and not player_controller.is_on_floor():
			animation_player.play("WallJump")
		elif not player_controller.is_on_floor():
			animation_player.play("VerticalAerialMov")
		elif abs(player_controller.velocity.x) > 1.0:
			animation_player.play("Walk")
		else:
			animation_player.play("Idle")
	
	var input_dir := Input.get_axis("Move_Left", "Move_Right")
	
	if is_shifting == false and input_dir != player_controller.direction and abs(player_controller.velocity.x) > 1.0 and player_controller.is_on_floor() == true:
		is_shifting = true
		animation_player.play("Shift")
		await get_tree().create_timer(0.3).timeout
		is_shifting = false
