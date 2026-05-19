extends HBoxContainer

@export var player: Node2D
@export var texture: TextureRect
@export var weapon_name_text: Label
@export var animator: AnimationPlayer

func _ready() -> void:
	if player:
		if player.has_signal("weapon_equipped"):
			player.weapon_equipped.connect(_on_weapon_equipped)
		
		if "weapon_equipe" in player and player.weapon_equipe != null:
			_on_weapon_equipped(player.weapon_equipe)

func _on_weapon_equipped(weapon) -> void:
	if not weapon.cooldown_finich.is_connected(attack_is_ready):
		weapon.cooldown_finich.connect(attack_is_ready)
	if not weapon.attack.is_connected(is_attacking):
		weapon.attack.connect(is_attacking)
	if weapon_name_text:
		weapon_name_text.text = str(weapon.weapon_name)
	attack_is_ready()

func attack_is_ready():
	if player and "weapon_equipe" in player and player.weapon_equipe:
		texture.texture = player.weapon_equipe.attack_icon
		animator.play("ReloadAttack")

func is_attacking():
	if player and "weapon_equipe" in player and player.weapon_equipe:
		texture.texture = player.weapon_equipe.attack_icon_use
		animator.play("UseAttack")
