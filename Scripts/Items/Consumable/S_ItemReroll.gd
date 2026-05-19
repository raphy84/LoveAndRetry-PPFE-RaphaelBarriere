extends Item
class_name ItemReroll

func on_consume(actor: Node2D) -> void:
	var wingmans = get_tree().get_nodes_in_group("Wingman")
	var nearest_wingman = null
	var min_dist = INF
	
	for wingman in wingmans:
		var dist = wingman.global_position.distance_to(Self.global_position if is_instance_valid(Self) else Vector2.ZERO)
		if dist < min_dist:
			min_dist = dist
			nearest_wingman = wingman
			
	if nearest_wingman and nearest_wingman.has_method("_trigger_reroll"):
		# In case we pass an error, call deferred or call directly
		nearest_wingman._trigger_reroll(actor)
