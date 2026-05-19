extends Label

@export var stats: PlayerStats
@export var animator: AnimationPlayer
@export var interact_manager: Node2D

var last_gold: int = -1

func _ready() -> void:
	if stats:
		stats.new_stats.connect(_on_new_stats)
		last_gold = stats.gold
		_on_new_stats()
	if interact_manager:
		interact_manager.connect("shop_item_detected", _on_shop_item_detected)

func _on_new_stats() -> void:
	if last_gold != -1 and stats.gold > last_gold:
		_play_gain_animation()
	last_gold = stats.gold
	text = str(stats.gold)
	
func _on_shop_item_detected(detected: bool) -> void:
	if detected:
		if animator.current_animation != "CanBye":
			animator.play("CanBye")
	else:
		if animator.current_animation != "Idle":
			animator.play("Idle")

func _play_gain_animation() -> void:
	# Subtle pulse effect "moins fort" than CanBye
	var gold_logo = get_node_or_null("../GoldLogo")
	var tween = create_tween().set_parallel(true)
	
	# Target font size is 44 (CanBye uses 50, default is 39)
	if label_settings:
		tween.tween_property(label_settings, "font_size", 44, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if gold_logo and gold_logo.label_settings:
		tween.tween_property(gold_logo.label_settings, "font_size", 44, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	
	# Reset back to 39
	tween.chain().set_parallel(true)
	if label_settings:
		tween.tween_property(label_settings, "font_size", 39, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	if gold_logo and gold_logo.label_settings:
		tween.tween_property(gold_logo.label_settings, "font_size", 39, 0.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
