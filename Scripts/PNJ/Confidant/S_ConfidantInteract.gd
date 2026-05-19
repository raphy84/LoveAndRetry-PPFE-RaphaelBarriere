extends Area2D

func interact(player: Node2D) -> void:
	if get_parent().has_method("interact"):
		get_parent().interact(player)
