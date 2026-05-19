extends Control

@export var retry_button: Button
@export var animation_player: AnimationPlayer

func _ready() -> void:
	# Masque le menu au démarrage
	$CanvasLayer/Control.hide()
	process_mode = Node.PROCESS_MODE_ALWAYS # Pour s'assurer de bien fonctionner
	
	if retry_button:
		retry_button.pressed.connect(_on_retry_pressed)
		# Synchronise le survol souris
		retry_button.mouse_entered.connect(func(): retry_button.grab_focus())

func play_demo_finish() -> void:
	# Rend le menu visible et joue l'animation de fondu au noir
	$CanvasLayer/Control.show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	
	if animation_player and animation_player.has_animation("fade_in"):
		animation_player.play("fade_in")
		await animation_player.animation_finished
	
	# Donne le focus au bouton de retry
	if retry_button:
		retry_button.grab_focus()

func _input(event: InputEvent) -> void:
	# Permet de valider avec le bouton A (Joypad 0) de la manette
	if $CanvasLayer/Control.visible and event is InputEventJoypadButton:
		if event.button_index == JOY_BUTTON_A and event.pressed:
			if retry_button and retry_button.has_focus():
				retry_button.pressed.emit()
				get_viewport().set_input_as_handled()

func _on_retry_pressed() -> void:
	# Désactive les entrées temporairement
	set_process_input(false)
	if retry_button:
		retry_button.disabled = true
		
	# Relance le niveau actuel en arrière-plan pendant que l'écran est noir !
	get_tree().reload_current_scene()
	
	# Attendre un court instant pour s'assurer que le rechargement est effectif
	await get_tree().process_frame
	
	# Jouer l'animation de sortie en fondu (fade out) pour dévoiler le niveau rechargé
	if animation_player and animation_player.has_animation("fade_out"):
		animation_player.play("fade_out")
		await animation_player.animation_finished
		
	# Masquer complètement le conteneur du widget de transition et réactiver les contrôles
	$CanvasLayer/Control.hide()
	if retry_button:
		retry_button.disabled = false
	set_process_input(true)
