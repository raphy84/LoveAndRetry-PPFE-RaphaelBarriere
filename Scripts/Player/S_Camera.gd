extends Camera2D

@export var target: Node2D
@export var follow_speed: float = 5.0
@export var vertical_offset: float = 100.0
@export var damage: float = 100
@export var camera_1: Camera2D
@export var camera_2: Camera2D

@export_category("Shake Settings")
@export var shake_power: float = 6.8
@export var shake_duration: float = 0.2

@export_category("Fall Settings")
@export var fall_damage_percent: float = 10.0
@export var fall_repulsion_force: float = 600.0
@export var fall_repulsion_force_locked: float = 600.0  # Répulsion quand la caméra est verrouillée
@export var fall_camera_drop: float = 200.0

var fixed_x: float
var highest_y: float
var camera_locked: bool = false
var locked_y: float = 0.0

var focus_confidant: bool = false
var focus_pos: Vector2 = Vector2.ZERO
var pnj_zoom_strength: float = 2.1
var _focus_tween: Tween = null

func _ready() -> void:
	fixed_x = global_position.x
	highest_y = global_position.y - vertical_offset

func _physics_process(delta: float) -> void:
	if focus_confidant:
		return
		
	if camera_locked:
		global_position = Vector2(fixed_x, locked_y)
		return
		
	if target:
		var target_y = target.global_position.y - vertical_offset

		if target_y < highest_y:
			highest_y = target_y

		global_position.y = lerp(global_position.y, highest_y, follow_speed * delta)
		global_position.x = fixed_x

func Focus_PNJ(pos: Vector2, active: bool, zoom_strength: float = 2.1) -> void:
	focus_confidant = active
	focus_pos = pos
	
	if active == true:
		pnj_zoom_strength = zoom_strength
		if camera_1 and camera_1.is_current():
			camera_2.global_position = global_position
			camera_2.zoom = zoom
			camera_2.make_current()
			
		if _focus_tween and _focus_tween.is_valid():
			_focus_tween.kill()
		_focus_tween = get_tree().create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_focus_tween.tween_property(camera_2, "global_position", pos, 0.4)
		_tween_camera_zoom(zoom_strength, 0.35)
	else:
		var zoom_tween = _tween_camera_zoom(2.1, 0.3)
		move_to_position(Vector2.ZERO, 0.3)
		
		if zoom_tween:
			await zoom_tween.finished
		
		if not focus_confidant:
			if camera_1:
				camera_2.global_position = camera_1.global_position
				camera_1.make_current()

func _tween_camera_zoom(target_zoom: float, duration: float) -> Tween:
	var tween = get_tree().create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(camera_2, "zoom", Vector2(target_zoom, target_zoom), duration)
	return tween

func lock_camera(y_position: float, duration: float = 1.0) -> void:
	if not camera_locked:
		locked_y = global_position.y
	
	camera_locked = true
	var tween = get_tree().create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "locked_y", y_position, duration)

func unlock_camera() -> void:
	camera_locked = false
	highest_y = global_position.y

func _on_area_2d_body_entered(body: Node2D) -> void:
	if body == target:
		if target.get("health_sytem"):
			var hs = target.health_sytem
			var dmg = hs.max_health * (fall_damage_percent / 100.0)
			hs.take_damage(int(max(1, dmg)), 0, target.global_position, false, true)
		
		if "velocity" in target:
			var repulsion = fall_repulsion_force_locked if camera_locked else fall_repulsion_force
			target.velocity.y = -repulsion

		highest_y += fall_camera_drop

		apply_shake()
		return
	
	if camera_locked == true:
		if body.has_method("take_damage"):
			body.take_damage(damage, 0, global_position, false)
			return
	
		for child in body.get_children():
			if child.has_method("take_damage"):
				child.take_damage(damage, 0, global_position, false)
				return

func _reload_scene() -> void:
	if has_node("/root/ScreenTransition"):
		get_node("/root/ScreenTransition").play_death_transition()
	else:
		get_tree().reload_current_scene()

func move_to_position(location: Vector2, duration: float) -> void:
	var tween = get_tree().create_tween()
	tween.set_trans(Tween.TRANS_SINE)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(camera_2, "position", location, duration)
	await tween.finished

func apply_shake(strength: float = -1, duration: float = -1) -> void:
	var s = strength if strength > 0 else shake_power
	var d = duration if duration > 0 else shake_duration
	
	var tween = get_tree().create_tween()
	for cam in [camera_1, camera_2]:
		if cam:
			for i in range(5):
				var random_offset = Vector2(randf_range(-s, s), randf_range(-s, s))
				tween.tween_property(cam, "offset", random_offset, d / 5.0)
			tween.tween_property(cam, "offset", Vector2.ZERO, d / 10.0)
