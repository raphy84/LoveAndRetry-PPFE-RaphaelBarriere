extends Node

## Signal emitted when the active input device switches between Keyboard/Mouse and Gamepad.
signal device_changed(is_gamepad: bool)

## The current active device state. True if using a Joypad/Gamepad, False if Keyboard/Mouse.
var is_gamepad: bool = false

func _ready() -> void:
	# Ensure this singleton runs even when the scene tree is paused (crucial for menus/pauses)
	process_mode = PROCESS_MODE_ALWAYS

func _input(event: InputEvent) -> void:
	# Detect Keyboard or Mouse actions
	if event is InputEventKey or event is InputEventMouseButton:
		_set_gamepad(false)
	# Detect Mouse movement (ignoring micro-vibrations)
	elif event is InputEventMouseMotion:
		if event.relative.length_squared() > 2.0:
			_set_gamepad(false)
	# Detect Gamepad buttons
	elif event is InputEventJoypadButton:
		_set_gamepad(true)
	# Detect Gamepad joystick movement (filtering out stick drift with a deadzone)
	elif event is InputEventJoypadMotion:
		if abs(event.axis_value) > 0.4:
			_set_gamepad(true)

func _set_gamepad(value: bool) -> void:
	if is_gamepad != value:
		is_gamepad = value
		device_changed.emit(is_gamepad)
