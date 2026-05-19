extends Node2D
class_name ScreenTransitionManager

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var label: Label = $CanvasLayer/Control/Background/Label

var _is_transitioning: bool = false

func _ready() -> void:
	# Initialise l'état : on cache le texte de mort et on lance la transition de sortie
	# pour révéler le jeu au tout premier démarrage ou après le chargement.
	if label:
		label.modulate.a = 0.0
	
	_play_out_transition()

func play_death_transition() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	
	# Smoothly fade out game music on death
	if has_node("/root/AudioManager") or AudioManager:
		AudioManager.fade_out_game_music(1.5)

	# Joue l'animation d'entrée de mort (le fond noir descend du haut et le texte apparaît)
	if animation_player.has_animation("slide_in_death"):
		animation_player.play("slide_in_death")
	else:
		# Fallback si l'animation n'existe pas
		push_warning("Animation 'slide_in_death' non trouvée.")
		_is_transitioning = false
		get_tree().reload_current_scene()
		return
		
	# Attend la fin de l'animation de manière complètement dynamique (s'adapte à toute durée !)
	await animation_player.animation_finished
	
	# Recharge la scène courante
	get_tree().reload_current_scene()
	
	# Attend que la nouvelle scène soit bien instanciée et intégrée dans l'arbre
	await get_tree().process_frame
	
	# Joue l'animation de sortie pour révéler la scène rechargée
	_play_out_transition()

func play_normal_transition() -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	
	# Joue une transition d'entrée normale (sans le texte de mort)
	if animation_player.has_animation("slide_in_normal"):
		animation_player.play("slide_in_normal")
	else:
		push_warning("Animation 'slide_in_normal' non trouvée.")
		_is_transitioning = false
		get_tree().reload_current_scene()
		return
		
	await animation_player.animation_finished
	
	get_tree().reload_current_scene()
	await get_tree().process_frame
	
	_play_out_transition()

func transition_to_scene(target_scene_path: String) -> void:
	if _is_transitioning:
		return
	_is_transitioning = true
	
	# Assure que le texte de mort est caché
	if label:
		label.modulate.a = 0.0
		
	# Joue une transition d'entrée normale (sans le texte de mort)
	if animation_player.has_animation("slide_in_normal"):
		animation_player.play("slide_in_normal")
	else:
		push_warning("Animation 'slide_in_normal' non trouvée.")
		_is_transitioning = false
		get_tree().change_scene_to_file(target_scene_path)
		return
		
	await animation_player.animation_finished
	
	# Change vers la nouvelle scène
	get_tree().change_scene_to_file(target_scene_path)
	await get_tree().process_frame
	
	_play_out_transition()

func _play_out_transition() -> void:
	# Automatically play the correct music based on current scene type
	if has_node("/root/AudioManager") or AudioManager:
		var current_scene = get_tree().current_scene
		if current_scene:
			var path = current_scene.scene_file_path
			if "MainMenu" in path or "W_MainMenu" in path:
				AudioManager.play_menu_music()
			else:
				AudioManager.play_game_music()

	if animation_player.has_animation("slide_out"):
		animation_player.play("slide_out")
		await animation_player.animation_finished
	
	_is_transitioning = false
