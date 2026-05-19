extends Node
class_name Item

signal purchased(item: Item)
signal purchase_failed(item: Item)
signal picked_up(item: Item)

@export_category("References")
@export var data: PlayerStats
@export var Self: CharacterBody2D
@export var pickupZone: Area2D
@export var globalAnimator: AnimationPlayer
@export var item_design: Sprite2D
var player: Node2D

@export_category("Datas")
@export var item_name: String = ""
@export_multiline var item_description: String = ""
@export var charisma: int = 0
@export var courage: int = 0
@export var desire: int = 0
@export var ego: int = 0
@export var luck: int = 0
@export var value: int = 0

@export_category("States")
@export var is_shop_item: bool = false
@export var is_cursed: bool = false
enum ItemType { PASSIVE, ACTIVE, CONSUMABLE }
@export var item_type: ItemType = ItemType.PASSIVE

var activate: bool = false
var is_picking_up: bool = false
var active_slot: int = 0
var item_source_scene: PackedScene = null  # Set by S_ItemSpawner at instantiation
var is_effect_active: bool = false

@export_category("Cooldown")
@export var cooldown: float = 0.0
var current_cooldown: float = 0.0:
	set(val):
		if val > current_cooldown and val > 0 and data:
			var patience = data.courage
			var reduction_ratio = clamp(patience / 250.0, 0.0, 1.0) * 0.60
			current_cooldown = val * (1.0 - reduction_ratio)
		else:
			current_cooldown = max(0.0, val)

@export_category("Physics")
@export var gravity: float = 900.0
@export var pickup_follow_speed: float = 5.0
@export var friction_x: float = 6.0
var velocity: Vector2 = Vector2.ZERO

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	if current_cooldown > 0:
		current_cooldown -= delta
	# Move toward player during pickup animation
	if is_picking_up and player != null:
		Self.global_position = Self.global_position.lerp(player.global_position, pickup_follow_speed * delta)
		return
	
	if activate == false:
		if is_shop_item == true:
			velocity = Vector2.ZERO
			Self.velocity = velocity
			return

		if not Self.is_on_floor():
			velocity.y += gravity * delta
		else:
			if velocity.y > 0:
				velocity.y = 0
		if abs(velocity.x) > 0:
			velocity.x = lerp(velocity.x, 0.0, friction_x * delta)

		Self.velocity = velocity
		Self.move_and_slide()
		velocity = Self.velocity

func interact(actor: Node2D) -> void:
	if activate != true:
		if item_type != ItemType.CONSUMABLE:
			var inv = actor.find_child("InventoryBackGround", true, false)
			if inv and inv.has_method("add_item"):
				if not inv.add_item(self):
					if inv.has_method("toggle_inventory") and not inv.is_open:
						inv.toggle_inventory()
					print("Inventory is FULL!")
					return

		var was_shop_item = is_shop_item
		if is_shop_item == true:
			if value > 0 and data.gold < value:
				purchase_failed.emit(self)
				_on_purchase_failed()
				return
			else:
				if value > 0:
					data.gold -= value
					var interact_manager = actor.find_child("InteractManager", true, false)
					if interact_manager and interact_manager.has_method("spawn_gold_effect"):
						interact_manager.spawn_gold_effect(-value, Self.global_position)
				
				AudioManager.play_sfx("buy")
				data.datas_Has_Change()
				purchased.emit(self)
				is_shop_item = false

		is_shop_item = false

		activate = true
		player = actor

		if item_type == ItemType.CONSUMABLE:
			Self.set_collision_layer_value(16, false)
			pickupZone.set_collision_layer_value(1, false)
			item_design.z_index = 7
			
			picked_up.emit(self)
			on_consume(actor)
			
			if not was_shop_item:
				AudioManager.play_sfx("item_pickup")
			
			is_picking_up = true
			globalAnimator.play("PickUpHidden")
			await globalAnimator.animation_finished
			Self.queue_free()
			return

		if not was_shop_item:
			AudioManager.play_sfx("item_pickup")

		data.charisma = data.charisma + charisma
		data.courage = data.courage + courage
		data.desire = data.desire + desire
		data.ego = data.ego + ego
		data.luck = data.luck + luck
		data.datas_Has_Change()

		Self.set_collision_layer_value(16, false)
		pickupZone.set_collision_layer_value(1, false)
		item_design.z_index = 7
		
		# Emit immediately so Wingman can disable others right away (before await)
		picked_up.emit(self)
		
		# Play pickup animation while moving toward player
		is_picking_up = true
		globalAnimator.play("PickUpHidden")
		await globalAnimator.animation_finished
		is_picking_up = false
		item_design.visible = false

func drop(drop_position: Vector2):
	if is_cursed:
		return
	if active_slot > 0 and is_instance_valid(player):
		var inv = player.find_child("InventoryBackGround", true, false)
		if inv and inv.activable_item_box:
			inv.activable_item_box.unequip_item(self)
			
	Self.global_position = drop_position
	data.charisma = data.charisma - charisma
	data.courage = data.courage - courage
	data.desire = data.desire - desire
	data.ego = data.ego - ego
	data.luck = data.luck - luck
	data.datas_Has_Change()
	activate = false
	is_picking_up = false
	pickupZone.set_collision_layer_value(1, true)
	pickupZone.set_deferred("monitoring", true)
	pickupZone.set_deferred("monitorable", true)
	item_design.visible = true
	Self.set_collision_layer_value(16, true)
	velocity.y = -40
	globalAnimator.play("Drop")
	item_design.z_index = 4

func _on_purchase_failed() -> void:
	if globalAnimator and globalAnimator.has_animation("PurchaseFailed"):
		globalAnimator.play("PurchaseFailed")
	print("Not enough gold to buy ", Self.name)

func activate_item() -> void:
	pass

func on_consume(_actor: Node2D) -> void:
	pass
