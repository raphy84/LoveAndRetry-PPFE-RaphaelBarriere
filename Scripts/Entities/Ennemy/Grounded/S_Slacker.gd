extends Ennemy

var target : Node2D
var CanShoot : bool = false

@export var shoot_interval: float = 1.0
@export var projectile_scene: PackedScene
@export var datas: PlayerStats
@export var animator: AnimationPlayer
@export var shoot_point: Node2D
var CanIdle: bool = true

var shoot_timer: float = 0.0

func _process(delta: float) -> void:
	if CanShoot == true and target != null and projectile_scene != null:
		shoot_timer -= delta
		if shoot_timer <= 0:
			shoot_timer = shoot_interval
			shoot_timer = ceil(shoot_timer / (1 + datas.courage * 0.01))
			_shoot()
#ceil(damage * (1 + resource.charisma * 0.01))
	if is_on_floor() == false:
		CanIdle = true
		if velocity.y < 0.0:
			animator.play("Bump")
		if velocity.y > 0.0:
			animator.play("Fall")
	else:
		if CanIdle == true:
			CanIdle = false
			animator.play("Idle")

func _shoot() -> void:
	if is_on_floor():
		animator.play("Shoot")
		await get_tree().create_timer(0.4).timeout
		
		var projectile = projectile_scene.instantiate()
		get_tree().current_scene.add_child(projectile)
		projectile.global_position = shoot_point.global_position
		
		# On passe la cible au projectile, lui se débrouille pour la direction
		projectile.set_target(target)
		AudioManager.play_sfx("slacker_shoot")
		
		await get_tree().create_timer(0.1).timeout
		animator.play("Idle")


func _on_area_2d_body_entered(body: Node2D) -> void:
	target = body
	CanShoot = true


func _on_area_2d_body_exited(body: Node2D) -> void:
	CanShoot = false
