extends Node

## Le sprite qui sera modifié lors de l'initialisation
@export var building_sprite: Sprite2D

## Liste des textures aléatoires possibles (CompressedTexture2D)
@export var textures_list: Array[CompressedTexture2D] = []

## Si coché, le bâtiment est sur un "trou" (plafond). Flip aléatoire sur V, sinon sur H.
@export var is_on_hole: bool = false

func _ready() -> void:
	if building_sprite:
		if is_on_hole:
			# Flip vertical aléatoire pour les bâtiments au plafond (trous)
			building_sprite.flip_v = randi() % 2 == 0
			building_sprite.flip_h = false
		else:
			# Flip horizontal aléatoire par défaut
			building_sprite.flip_h = randi() % 2 == 0
			building_sprite.flip_v = false
		
		if textures_list.size() > 0:
			# Choisit une texture aléatoire dans le tableau
			var selected_texture = textures_list.pick_random()
			
			# Applique la texture au sprite sélectionné
			building_sprite.texture = selected_texture
