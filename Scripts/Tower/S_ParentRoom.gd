extends Node2D
class_name S_ParentRoom

enum RoomSize {little, medium, large, giant}

@export var room_name: String
@export var entry_node: Node2D
@export var exit_node: Node2D
@export var entry_size: RoomSize
@export var exit_size: RoomSize
@export var progression: float = 0.0 # From 0 to 100
