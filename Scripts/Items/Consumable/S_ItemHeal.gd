extends Item
class_name ItemHeal

@export var heal_loot_scene: PackedScene = preload("res://Prefabs/Items/Loots/SC_LootHeal.tscn")
@export_range(0, 100, 1) var heal_percentage: float = 75.0

func on_consume(actor: Node2D) -> void:
	var max_hp = 100.0 # Default fallback
	var health_node = actor.find_child("HealthSytem", true, false)
	if health_node:
		if "max_health" in health_node:
			max_hp = health_node.max_health
		elif health_node.has_method("get_max_health"):
			max_hp = health_node.get_max_health()

	var target_healing = int(max_hp * (heal_percentage / 100.0))
	var loot_count = int(ceil(target_healing / 10.0))
	
	for i in range(loot_count):
		call_deferred("_spawn_heal_loot")

func _spawn_heal_loot() -> void:
	if heal_loot_scene == null: return
	
	var loot = heal_loot_scene.instantiate()
	var current_scene = get_tree().current_scene
	if current_scene:
		current_scene.add_child(loot)
		loot.global_position = Self.global_position if is_instance_valid(Self) else Vector2.ZERO
	
	# Force heal amount to 10
	if "heal_amount" in loot:
		loot.heal_amount = 10
		
	# Physics propulsion
	if loot is CharacterBody2D:
		var angle = randf_range(-PI, PI)
		var force = randf_range(200.0, 400.0)
		loot.velocity = Vector2.RIGHT.rotated(angle) * force
