extends Node
class_name InputPromptSwapper

@export_category("Textures")
@export var keyboard_texture: Texture2D
@export var gamepad_texture: Texture2D

@export_category("Target Node")
## The node whose texture will be changed. If left empty, it defaults to the parent node of this script.
@export var target_node: Node

@export_category("Settings")
## If true, hides the target node if the texture for the active device is not assigned.
@export var hide_if_missing: bool = false

func _ready() -> void:
	# Default to parent if no target node is specified
	if not target_node:
		target_node = get_parent()
		
	# Connect to the global input device manager
	var manager = get_node_or_null("/root/InputDeviceManager")
	if manager:
		manager.device_changed.connect(_on_device_changed)
	
	# Initial update
	_update_texture()

func _on_device_changed(_is_gamepad: bool) -> void:
	_update_texture()

func _update_texture() -> void:
	if not target_node:
		return
	
	var is_gamepad: bool = false
	var manager = get_node_or_null("/root/InputDeviceManager")
	if manager:
		is_gamepad = manager.is_gamepad
		
	var active_texture: Texture2D = gamepad_texture if is_gamepad else keyboard_texture
	
	# Handle missing textures
	if not active_texture:
		if hide_if_missing:
			_set_node_visible(false)
			_apply_texture(null)
		return
	
	if hide_if_missing:
		_set_node_visible(true)
		
	_apply_texture(active_texture)

func _apply_texture(tex: Texture2D) -> void:
	if not target_node:
		return
		
	if target_node is TextureButton:
		target_node.texture_normal = tex
	elif "texture" in target_node:
		target_node.texture = tex
	else:
		push_warning("InputPromptSwapper: Target node does not have a 'texture' or 'texture_normal' property.")

func _set_node_visible(is_visible: bool) -> void:
	if target_node and "visible" in target_node:
		target_node.visible = is_visible
