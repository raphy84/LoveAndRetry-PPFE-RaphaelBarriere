extends TextureProgressBar

@export var HealthSysteme : Node2D
@export var Self : TextureProgressBar
@export var SelfLost : TextureProgressBar
@export var text_num_health : Label
@export var lost_delay: float = 0.6  # Délai avant que la barre rouge bouge

var tween_lost: Tween = null
var tween_label: Tween = null

func _ready() -> void:
	HealthSysteme.gain_damage.connect(new_health)
	HealthSysteme.gain_health.connect(new_health)
	SelfLost.max_value = HealthSysteme.max_health
	SelfLost.value = HealthSysteme.max_health

func new_health():
	if Self.value != HealthSysteme.current_health:
	# Annule le tween en cours si on resubit des dégâts avant la mise à jour
		if tween_lost != null and tween_lost.is_running():
			tween_lost.kill()

	# Relance le délai avant de bouger SelfLost
		tween_lost = create_tween()
		tween_lost.tween_interval(lost_delay)
		tween_lost.tween_property(SelfLost, "value", HealthSysteme.current_health, 0.3)

	# Changement instantané de self_modulate du label
		if tween_label != null and tween_label.is_running():
			tween_label.kill()

		text_num_health.self_modulate = Color("a39755")
		tween_label = create_tween()
		tween_label.tween_interval(0.2)
		tween_label.tween_callback(func(): text_num_health.self_modulate = Color("c87473"))

	Self.max_value = HealthSysteme.max_health
	Self.value = HealthSysteme.current_health
	SelfLost.max_value = HealthSysteme.max_health
	text_num_health.text = str(int(Self.value))
