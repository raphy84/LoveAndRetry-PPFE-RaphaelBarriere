extends Area2D

@export_category("References")
@export var item_button: Control

@export_category("Datas")
@export var start_propulsion: float = 850.0
@export var weapons_array: Array[WeaponParent] = []
@export var selected_weapon: int = 0

@export_category("Ressources")
@export var player : PlayerStats
@export var monster : PlayerStats = preload("res://Ressources/Entities/MonstersStats.tres")

var player_in_zone: Node2D = null

func _ready() -> void:
	Engine.time_scale = 1
	player.reset()
	
	# Automatically reference the ItemButton child node if not set manually in inspector
	if not item_button:
		item_button = get_node_or_null("ItemButton")
		
	# Hide prompt initially until player enters the zone
	if item_button:
		item_button.visible = false

func _process(_delta: float) -> void:
	if player_in_zone and Input.is_action_just_pressed("Jump"):
		call_deferred("_trigger_starter", player_in_zone)

func _trigger_starter(actor: Node2D) -> void:
	if "velocity" in actor:
		actor.velocity.x = 0
		actor.velocity.y = -start_propulsion
		AudioManager.play_sfx("propulsion")
		if actor is PlayerController:
			actor.jump_available = false
			
		if selected_weapon >= 0 and selected_weapon < weapons_array.size():
			var node = weapons_array[selected_weapon]
			if node.has_method("Select"):
				node.Select()
			# Envoie la référence de l'arme au PlayerController
			if actor is PlayerController:
				actor.weapon_equipe = node

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		player_in_zone = body
		if item_button:
			item_button.visible = true

func _on_body_exited(body: Node2D) -> void:
	if body.name == "Player":
		player_in_zone = null
		if item_button:
			item_button.visible = false
