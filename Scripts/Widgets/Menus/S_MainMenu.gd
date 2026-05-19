extends Control

@export var play_button: Button
@export var options_button: Button
@export var quit_button: Button
@export var animation_player: AnimationPlayer

@onready var buttons: Array[Button] = [play_button, quit_button]
var current_focus_index: int = 0

func _ready() -> void:
	# Start menu theme chiptune
	if has_node("/root/AudioManager") or Engine.has_singleton("AudioManager") or AudioManager:
		AudioManager.play_menu_music()

	# Masquer le curseur ou l'afficher selon l'usage
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	# Configuration et connexion des signaux
	if play_button:
		play_button.pressed.connect(_on_play_pressed)
	if options_button:
		options_button.pressed.connect(_on_options_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)
		
	# Synchronise le focus et le survol souris
	for i in range(buttons.size()):
		var btn = buttons[i]
		if btn:
			# Création d'une variable locale dans la boucle pour éviter les problèmes de capture de scope
			var index = i
			btn.mouse_entered.connect(func(): _on_button_hovered(index))
			btn.focus_entered.connect(func(): _on_button_focused(index))
			
	# Donne le focus initial au bouton Play
	if play_button:
		play_button.grab_focus()

func _input(event: InputEvent) -> void:
	# Navigation avec les mappings existants (D-pad ou Joystick)
	if event.is_action_pressed("Inventory_Up"):
		_navigate(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("Inventory_Down"):
		_navigate(1)
		get_viewport().set_input_as_handled()
		
	# Activation avec la manette (Bouton Joypad 0 - Généralement le bouton 'A' / 'Croix')
	if event is InputEventJoypadButton:
		if event.button_index == JOY_BUTTON_A and event.pressed:
			var focused_node = get_viewport().gui_get_focus_owner()
			if focused_node in buttons:
				focused_node.pressed.emit()
				get_viewport().set_input_as_handled()

func _navigate(dir: int) -> void:
	current_focus_index = (current_focus_index + dir + buttons.size()) % buttons.size()
	if buttons[current_focus_index]:
		buttons[current_focus_index].grab_focus()

func _on_button_hovered(index: int) -> void:
	current_focus_index = index
	if buttons[index] and not buttons[index].has_focus():
		buttons[index].grab_focus()

func _on_button_focused(index: int) -> void:
	current_focus_index = index

func _on_play_pressed() -> void:
	# Désactive les inputs pour empêcher de multiples clics
	set_process_input(false)
	for btn in buttons:
		if btn:
			btn.disabled = true
			
	# Smoothly fade out menu theme
	if has_node("/root/AudioManager") or AudioManager:
		AudioManager.fade_out_menu_music(1.0)

	# Joue l'animation de fondu au noir locale sur le menu
	if animation_player and animation_player.has_animation("fade_to_black"):
		animation_player.play("fade_to_black")
		await animation_player.animation_finished
		
	# Lance la scène de jeu avec une transition au noir via notre Autoload ScreenTransition
	if has_node("/root/ScreenTransition"):
		get_node("/root/ScreenTransition").transition_to_scene("res://Levels/LV_DebugProssMap.tscn")
	else:
		get_tree().change_scene_to_file("res://Levels/LV_DebugProssMap.tscn")

func _on_options_pressed() -> void:
	# Bouton d'options (esthétique ou simple effet de rebond)
	var tween = create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(options_button, "scale", Vector2(1.1, 1.1), 0.15)
	tween.tween_property(options_button, "scale", Vector2(1.0, 1.0), 0.15)

func _on_quit_pressed() -> void:
	# Ferme le jeu proprement
	get_tree().quit()
