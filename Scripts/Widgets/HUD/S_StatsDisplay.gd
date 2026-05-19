extends Node

@export var stats: PlayerStats

@export var CHARISMA: Label
@export var PACIENCE: Label
@export var COURAGE: Label
@export var DESIRE: Label
@export var LUCK: Label

func _ready() -> void:
	if stats:
		stats.new_stats.connect(_on_new_stats)
		_on_new_stats() # Initial update

func _on_new_stats() -> void:
	CHARISMA.text = str(stats.charisma)
	PACIENCE.text = str(stats.courage)
	COURAGE.text = str(stats.desire)
	DESIRE.text = str(stats.ego)
	LUCK.text = str(stats.luck)
