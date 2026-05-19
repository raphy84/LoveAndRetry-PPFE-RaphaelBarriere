extends Node

# --- Preloaded Sounds ---
var sfx_library = {
	"jump": preload("res://Audio/SFX/jump.wav"),
	"dash": preload("res://Audio/SFX/dash.wav"),
	"hurt": preload("res://Audio/SFX/hurt.wav"),
	"death": preload("res://Audio/SFX/death.wav"),
	"enemy_die": preload("res://Audio/SFX/enemy_die.wav"),
	"coin": preload("res://Audio/SFX/coin.wav"),
	"heal": preload("res://Audio/SFX/heal.wav"),
	"buy": preload("res://Audio/SFX/buy.wav"),
	"shoot": preload("res://Audio/SFX/shoot.wav"),
	"item_pickup": preload("res://Audio/SFX/item_pickup.wav"),
	"item_active": preload("res://Audio/SFX/item_active.wav"),
	"menu_move": preload("res://Audio/SFX/menu_move.wav"),
	"menu_select": preload("res://Audio/SFX/menu_select.wav"),
	"slacker_shoot": preload("res://Audio/SFX/slacker_shoot.wav"),
	"nailer_charge": preload("res://Audio/SFX/nailer_charge.wav"),
	"nailer_impact": preload("res://Audio/SFX/nailer_impact.wav"),
	"hit_enemy": preload("res://Audio/SFX/hit_enemy.wav"),
	"inv_move": preload("res://Audio/SFX/inv_move.wav"),
	"inv_equip": preload("res://Audio/SFX/inv_equip.wav"),
	"inv_drop": preload("res://Audio/SFX/inv_drop.wav"),
	"wall_slide": preload("res://Audio/SFX/wall_slide.wav"),
	"land": preload("res://Audio/SFX/land.wav"),
	"down_hop": preload("res://Audio/SFX/down_hop.wav"),
	"victory": preload("res://Audio/SFX/victory.wav"),
	"fight_room_clear": preload("res://Audio/SFX/fight_room_clear.wav"),
	"level_start": preload("res://Audio/SFX/level_start.wav"),
	"propulsion": preload("res://Audio/SFX/propulsion.wav"),
	"axe_charge": preload("res://Audio/SFX/axe_charge.wav"),
	"hit_wall": preload("res://Audio/SFX/hit_wall.wav"),
	"enemy_hit_wall": preload("res://Audio/SFX/enemy_hit_wall.wav"),
	"enemy_hurt": preload("res://Audio/SFX/enemy_hurt.wav"),
	"interact_focus": preload("res://Audio/SFX/interact_focus.wav"),
	"axe_charged_ting": preload("res://Audio/SFX/axe_charged_ting.wav"),
	"coin_0": preload("res://Audio/SFX/coin_0.wav"),
	"coin_1": preload("res://Audio/SFX/coin_1.wav"),
	"coin_2": preload("res://Audio/SFX/coin_2.wav"),
	"coin_3": preload("res://Audio/SFX/coin_3.wav"),
	"heal_0": preload("res://Audio/SFX/heal_0.wav"),
	"heal_1": preload("res://Audio/SFX/heal_1.wav"),
	"heal_2": preload("res://Audio/SFX/heal_2.wav"),
	"heal_3": preload("res://Audio/SFX/heal_3.wav"),
	"shoot_0": preload("res://Audio/SFX/shoot_0.wav"),
	"shoot_1": preload("res://Audio/SFX/shoot_1.wav"),
	"shoot_2": preload("res://Audio/SFX/shoot_2.wav"),
	"enemy_hurt_0": preload("res://Audio/SFX/enemy_hurt_0.wav"),
	"enemy_hurt_1": preload("res://Audio/SFX/enemy_hurt_1.wav"),
	"enemy_hurt_2": preload("res://Audio/SFX/enemy_hurt_2.wav"),
	"jump_0": preload("res://Audio/SFX/jump_0.wav"),
	"jump_1": preload("res://Audio/SFX/jump_1.wav"),
	"jump_2": preload("res://Audio/SFX/jump_2.wav"),
	"jump_3": preload("res://Audio/SFX/jump_3.wav")
}

# --- Music Themes ---
var menu_music_stream = preload("res://Audio/menu_theme.mp3")
var game_music_stream = preload("res://Audio/game_theme.mp3")

var music_player_menu: AudioStreamPlayer2D
var music_player_game: AudioStreamPlayer2D

# ==========================================
# CONFIGURATION: MODIFIER LE VOLUME ICI
# (0.0 = Volume maximum, -12.0 = Volume doux en fond, -80.0 = Silence)
# ==========================================
var max_menu_volume: float = -12.0  # Volume cible pour la musique du Menu (en dB)
var max_game_volume: float = -12.0  # Volume cible pour la musique du Jeu (en dB)

var menu_target_volume: float = -80.0
var game_target_volume: float = -80.0

var fade_speed_menu: float = 40.0
var fade_speed_game: float = 40.0

var sounds_muted: bool = false

# --- Audio Pool ---
var pool_size: int = 8
var players: Array[AudioStreamPlayer] = []
var next_player_idx: int = 0

func _ready() -> void:
	# Create pool of players
	for i in range(pool_size):
		var p = AudioStreamPlayer.new()
		add_child(p)
		p.bus = "Master"
		players.append(p)
		
	# Initialize music players as 2D players with infinite hear range for global playback
	music_player_menu = AudioStreamPlayer2D.new()
	add_child(music_player_menu)
	music_player_menu.bus = "Master"
	music_player_menu.stream = menu_music_stream
	music_player_menu.max_distance = 1000000.0
	if music_player_menu.stream:
		if "loop" in music_player_menu.stream:
			music_player_menu.stream.loop = true
		elif "loop_mode" in music_player_menu.stream:
			music_player_menu.stream.loop_mode = 1 # LOOP_FORWARD
	music_player_menu.volume_db = -80.0

	music_player_game = AudioStreamPlayer2D.new()
	add_child(music_player_game)
	music_player_game.bus = "Master"
	music_player_game.stream = game_music_stream
	music_player_game.max_distance = 1000000.0
	if music_player_game.stream:
		if "loop" in music_player_game.stream:
			music_player_game.stream.loop = true
		elif "loop_mode" in music_player_game.stream:
			music_player_game.stream.loop_mode = 1 # LOOP_FORWARD
	music_player_game.volume_db = -80.0

	# Connect automated button sounds
	get_tree().node_added.connect(_on_node_added)
	
	# Hook up pre-existing buttons in scene tree
	_connect_buttons_recursive(get_tree().root)

var debug_timer: float = 0.0

func _process(delta: float) -> void:
	debug_timer += delta
	var print_debug = false
	if debug_timer >= 1.0:
		debug_timer = 0.0
		print_debug = true

	# Update menu music volume
	if is_instance_valid(music_player_menu):
		var prev_vol = music_player_menu.volume_db
		if music_player_menu.volume_db < menu_target_volume:
			music_player_menu.volume_db = min(menu_target_volume, music_player_menu.volume_db + fade_speed_menu * delta)
		elif music_player_menu.volume_db > menu_target_volume:
			music_player_menu.volume_db = max(menu_target_volume, music_player_menu.volume_db - fade_speed_menu * delta)
		
		if print_debug:
			print("[AudioManager] Menu music volume_db: ", music_player_menu.volume_db, " (target: ", menu_target_volume, ") playing: ", music_player_menu.playing)
		
		if menu_target_volume == -80.0 and music_player_menu.volume_db <= -79.9 and music_player_menu.playing:
			print("[AudioManager] Stopping Menu Music because it faded out completely.")
			music_player_menu.stop()

	# Update game music volume
	if is_instance_valid(music_player_game):
		var prev_vol = music_player_game.volume_db
		if music_player_game.volume_db < game_target_volume:
			music_player_game.volume_db = min(game_target_volume, music_player_game.volume_db + fade_speed_game * delta)
		elif music_player_game.volume_db > game_target_volume:
			music_player_game.volume_db = max(game_target_volume, music_player_game.volume_db - fade_speed_game * delta)
			
		if print_debug:
			print("[AudioManager] Game music volume_db: ", music_player_game.volume_db, " (target: ", game_target_volume, ") playing: ", music_player_game.playing)
			
		if game_target_volume == -80.0 and music_player_game.volume_db <= -79.9 and music_player_game.playing:
			print("[AudioManager] Stopping Game Music because it faded out completely.")
			music_player_game.stop()

func play_menu_music() -> void:
	sounds_muted = false
	menu_target_volume = max_menu_volume
	fade_speed_menu = 40.0 # Faster fade-in (1.5s)
	game_target_volume = -80.0
	
	print("[AudioManager] play_menu_music() called. Stream valid: ", menu_music_stream != null)
	if is_instance_valid(music_player_menu):
		print("[AudioManager] Menu Player playing status: ", music_player_menu.playing, " volume: ", music_player_menu.volume_db)
		if not music_player_menu.playing:
			music_player_menu.volume_db = -80.0
			music_player_menu.play()
			print("[AudioManager] Menu Player started playing! Active stream: ", music_player_menu.stream)

func fade_out_menu_music(duration: float = 1.5) -> void:
	print("[AudioManager] fade_out_menu_music() called with duration: ", duration)
	menu_target_volume = -80.0
	fade_speed_menu = 80.0 / duration

func play_game_music() -> void:
	sounds_muted = false
	game_target_volume = max_game_volume
	fade_speed_game = 40.0
	menu_target_volume = -80.0
	
	print("[AudioManager] play_game_music() called. Stream valid: ", game_music_stream != null)
	if is_instance_valid(music_player_game):
		print("[AudioManager] Game Player playing status: ", music_player_game.playing, " volume: ", music_player_game.volume_db)
		if not music_player_game.playing:
			music_player_game.volume_db = -80.0
			music_player_game.play()
			print("[AudioManager] Game Player started playing! Active stream: ", music_player_game.stream)

func fade_out_game_music(duration: float = 1.5) -> void:
	game_target_volume = -80.0
	fade_speed_game = 80.0 / duration

func play_sfx(name: String, volume_db: float = 0.0) -> void:
	if sounds_muted:
		return
		
	# Random variation selection for repetitive/stylized sounds
	var sound_name = name
	if name == "coin":
		sound_name = "coin_" + str(randi() % 4)
	elif name == "heal":
		sound_name = "heal_" + str(randi() % 4)
	elif name == "shoot":
		sound_name = "shoot_" + str(randi() % 3)
	elif name == "enemy_hurt":
		sound_name = "enemy_hurt_" + str(randi() % 3)
	elif name == "jump":
		sound_name = "jump_" + str(randi() % 4)

	if not sfx_library.has(sound_name):
		print("Warning: SFX '", sound_name, "' not found in library.")
		return
		
	var stream = sfx_library[sound_name]
	
	# Find first non-playing player, or round-robin if all are playing
	var player: AudioStreamPlayer = null
	for i in range(pool_size):
		var idx = (next_player_idx + i) % pool_size
		if not players[idx].playing:
			player = players[idx]
			next_player_idx = (idx + 1) % pool_size
			break
			
	if not player:
		# Fallback to current round-robin index
		player = players[next_player_idx]
		next_player_idx = (next_player_idx + 1) % pool_size
		
	player.stream = stream
	player.volume_db = volume_db
	player.play()

func _on_node_added(node: Node) -> void:
	_hook_button(node)

func _connect_buttons_recursive(node: Node) -> void:
	_hook_button(node)
	for child in node.get_children():
		_connect_buttons_recursive(child)

func _hook_button(node: Node) -> void:
	if node is Button:
		# Avoid duplicate connection
		if not node.pressed.is_connected(_on_button_pressed):
			node.pressed.connect(_on_button_pressed)
		if not node.mouse_entered.is_connected(_on_button_hover):
			node.mouse_entered.connect(_on_button_hover)
		if not node.focus_entered.is_connected(_on_button_hover):
			node.focus_entered.connect(_on_button_hover)

func _on_button_pressed() -> void:
	play_sfx("menu_select")

func _on_button_hover() -> void:
	play_sfx("menu_move")
