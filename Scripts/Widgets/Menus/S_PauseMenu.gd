extends Control

@export var resume_button: Button
@export var reset_button: Button
@export var quit_button: Button

@onready var buttons: Array[Button] = [resume_button, reset_button, quit_button]
var current_focus_index: int = 0
var is_active: bool = false

func _ready() -> void:
	# Cache le menu au départ
	$CanvasLayer/Control.hide()
	process_mode = Node.PROCESS_MODE_ALWAYS # Essentiel pour continuer de tourner quand le jeu est en pause !
	
	# Configuration et connexion des signaux
	if resume_button:
		resume_button.pressed.connect(_on_resume_pressed)
	if reset_button:
		reset_button.pressed.connect(_on_reset_pressed)
	if quit_button:
		quit_button.pressed.connect(_on_quit_pressed)
		
	# Synchronise le focus et le survol souris
	for i in range(buttons.size()):
		var btn = buttons[i]
		if btn:
			var index = i
			btn.mouse_entered.connect(func(): _on_button_hovered(index))
			btn.focus_entered.connect(func(): _on_button_focused(index))

func _input(event: InputEvent) -> void:
	# Ouvre ou ferme le menu avec l'action Paused
	if event.is_action_pressed("Paused"):
		# On ne veut pas activer la pause si on est sur l'écran du menu principal !
		var current_scene = get_tree().current_scene
		if current_scene and current_scene.name == "W_MainMenu":
			return
			
		toggle_pause()
		get_viewport().set_input_as_handled()
		return
		
	if not is_active:
		return
		
	# Navigation avec les mappings existants (D-pad ou Joystick)
	if event.is_action_pressed("Inventory_Up"):
		_navigate(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("Inventory_Down"):
		_navigate(1)
		get_viewport().set_input_as_handled()
		
	# Activation avec la manette (Bouton Joypad 0)
	if event is InputEventJoypadButton:
		if event.button_index == JOY_BUTTON_A and event.pressed:
			var focused_node = get_viewport().gui_get_focus_owner()
			if focused_node in buttons:
				focused_node.pressed.emit()
				get_viewport().set_input_as_handled()

func toggle_pause() -> void:
	is_active = !is_active
	get_tree().paused = is_active
	
	if is_active:
		$CanvasLayer/Control.show()
		# Assure que le curseur est visible
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		# Donne le focus initial au bouton Resume
		if resume_button:
			resume_button.grab_focus()
	else:
		$CanvasLayer/Control.hide()
		# Redonne le contrôle normal de la souris au jeu
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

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

func _on_resume_pressed() -> void:
	toggle_pause()

func _on_reset_pressed() -> void:
	# Désactive la pause globale et cache le menu
	is_active = false
	get_tree().paused = false
	$CanvasLayer/Control.hide()
	
	# Relance la partie en simulant la mort grâce à la transition de mort
	if has_node("/root/ScreenTransition"):
		get_node("/root/ScreenTransition").play_death_transition()
	else:
		get_tree().reload_current_scene()

func _on_quit_pressed() -> void:
	# Remet l'échelle du temps par défaut et ferme le jeu
	get_tree().paused = false
	get_tree().quit()
