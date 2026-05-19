extends Resource
class_name PlayerStats

@export_category("Datas")
@export var charisma: int = 0
@export var courage: int = 0
@export var desire: int = 0
@export var ego: int = 0

# -après-
@export var luck: int = 0

@export_category("Resources")
@export var gold: int = 0

signal new_stats

func reset():
	charisma = 0
	courage = 0
	desire = 0
	ego = 0
	gold = 0
	luck = 0

func datas_Has_Change():
	new_stats.emit()

func gain_gold(amount: int):
	gold += amount
	datas_Has_Change()
