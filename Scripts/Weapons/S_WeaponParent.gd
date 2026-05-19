extends Node2D
class_name WeaponParent

@export var weapon_name : String
@export var attack_icon : CompressedTexture2D
@export var attack_icon_use : CompressedTexture2D
@onready var player: Node2D = get_node("../Player")

signal charge_start
signal charge_end
signal attack
signal touch_enemy
signal cooldown_finich

var inventory_open: bool = false

func update_inventory_status() -> void:
	if player and "inventory_manager" in player and player.inventory_manager:
		inventory_open = player.inventory_manager.is_open
	else:
		inventory_open = false

func is_inventory_open(p: Node2D) -> bool:
	if p and "inventory_manager" in p and p.inventory_manager:
		return p.inventory_manager.is_open
	return false
