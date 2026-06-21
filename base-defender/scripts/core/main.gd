extends Node2D

#region Configuration

const SaveService = preload("res://scripts/systems/save_service.gd")

const STARTING_GOLD = 100
const SECRET_STARTING_GOLD = 170
const STARTING_BASE_HP = 10
const TOWER_COST = 10
const BASIC_ZOMBIE_REWARD = 10
const TITAN_ZOMBIE_REWARD = 30
const MAX_WAVES = 5
const FIRST_WAVE_ZOMBIES = 20
const ZOMBIES_PER_WAVE_INCREASE = 10
const BONUS_ROUND_ZOMBIES = 172
const BASE_ZOMBIE_SPEED = 100.0
const ZOMBIE_SPEED_INCREASE_PER_WAVE = 10.0
const BASE_ZOMBIE_HP = 10
const BASIC_ZOMBIE_HP_INCREASE_EARLY = 5
const BASIC_ZOMBIE_HP_INCREASE_LATE = 10
const TITAN_STARTING_HP = 100
const TITAN_HP_INCREASE_PER_WAVE = 25
const TITAN_STARTING_SPEED = 90.0
const TITAN_SPEED_INCREASE_PER_WAVE = 10.0
const BONUS_TITAN_STAT_MULTIPLIER = 1.15
const BASE_SPAWN_RATE = 0.7
const SPAWN_RATE_DECREASE_PER_WAVE = 0.07
const MIN_SPAWN_RATE = 0.25
const MAX_RANKING_ENTRIES = 5
const RANKING_SAVE_PATH = "user://ranking_scores.dat"
const SETTINGS_SAVE_PATH = "user://settings.cfg"
const TOWER_SELL_REFUND = 5
const FLYING_ZOMBIE_REWARD = 15
const FLYING_ZOMBIE_BASE_SPEED = 135.0
const FLYING_ZOMBIE_SPEED_INCREASE_PER_WAVE = 8.0
const FLYING_ZOMBIE_BASE_HP = 8
const FLYING_ZOMBIE_HP_INCREASE_PER_WAVE = 4
const MAP_TEXTURES = [
	preload("res://assets/sprites/maps/game_map1.png"),
	preload("res://assets/sprites/maps/game_map2.png"),
	preload("res://assets/sprites/maps/secret_map1.png")
]
const MAP_SCALES = [
	Vector2(0.642, 0.709),
	Vector2(0.688, 0.672),
	Vector2(0.676, 0.741)
]
const MAP_POSITIONS = [
	Vector2(0, 47),
	Vector2(-6, 46),
	Vector2(-5, 55)
]
const STANDARD_LEVEL_COUNT = 2
const SECRET_LEVEL_INDEX = 2
const SECRET_STAT_BOOST_INTERVAL = 30.0
const SECRET_STAT_BOOST_PERCENT = 15
const SECRET_STAT_BOOST_MULTIPLIER = 1.15
const SECRET_MIN_SPAWN_RATE = 0.08

#endregion

#region Runtime state

var base_hp = STARTING_BASE_HP
var gold = STARTING_GOLD
var current_wave = 0
var wave_active = false
var selected_shop_item = ""
var score = 0
var best_score = 0
var game_finished = false
var bonus_round_active = false
var bonus_round_preparing = false
var selected_tower = null
var ranking_scores = []
var current_level = 0
var secret_symbol_found = false
var secret_level_active = false
var survival_time = 0.0
var survival_timer_running = false
var new_game_button_mode = false
var secret_stat_boost_steps = 0
var secret_build_phase = false
var secret_zombies_defeated = 0

#endregion

#region Scene references

@onready var map_background = $MapBackground
@onready var board = $Board
@onready var towers = $Towers
@onready var zombies = $Zombies
@onready var projectiles = $Projectiles
@onready var spawner = $Spawner
@onready var game_ui = $GameUI
@onready var gold_label = $GameUI/Root/ShopBar/GoldLabel
@onready var score_label = $GameUI/Root/ShopBar/ScoreLabel
@onready var wave_label = $GameUI/Root/ShopBar/WaveLabel
@onready var level_label = $GameUI/Root/ShopBar/LevelLabel
@onready var base_label = $GameUI/Root/ShopBar/BaseLabel
@onready var status_label = $GameUI/Root/ShopBar/StatusLabel
@onready var turret_button = $GameUI/Root/ShopBar/TurretButton
@onready var tower_info_label = $GameUI/Root/ShopBar/TowerInfoLabel
@onready var damage_upgrade_button = $GameUI/Root/ShopBar/DamageUpgradeButton
@onready var speed_upgrade_button = $GameUI/Root/ShopBar/SpeedUpgradeButton
@onready var sell_tower_button = $GameUI/Root/ShopBar/SellTowerButton
@onready var start_wave_button = $GameUI/Root/ShopBar/StartWaveButton
@onready var fps_label = $GameUI/Root/FpsLabel
@onready var survival_time_label = $GameUI/Root/SurvivalTimeLabel
@onready var secret_sgb_button = $GameUI/Root/SecretSGBButton
@onready var end_screen = $EndScreen
@onready var end_label = $EndScreen/Root/CenterContainer/VBoxContainer/EndLabel
@onready var end_score_label = $EndScreen/Root/CenterContainer/VBoxContainer/ScoreLabel
@onready var ranking_label = $EndScreen/Root/CenterContainer/VBoxContainer/RankingLabel
@onready var restart_button = $EndScreen/Root/CenterContainer/VBoxContainer/ButtonRow/RestartButton
@onready var bonus_button = $EndScreen/Root/CenterContainer/VBoxContainer/ButtonRow/BonusButton
@onready var next_level_button = $EndScreen/Root/CenterContainer/VBoxContainer/ButtonRow/NextLevelButton
@onready var secret_level_button = $EndScreen/Root/CenterContainer/VBoxContainer/ButtonRow/SecretLevelButton
@onready var end_exit_button = $EndScreen/Root/CenterContainer/VBoxContainer/ButtonRow/ExitButton
@onready var main_menu = $MainMenu
@onready var start_button = $MainMenu/Root/VBoxContainer/StartButton
@onready var settings_button = $MainMenu/Root/VBoxContainer/SettingsButton
@onready var exit_button = $MainMenu/Root/VBoxContainer/ExitButton
@onready var main_menu_buttons = $MainMenu/Root/VBoxContainer
@onready var settings_panel = $MainMenu/Root/SettingsPanel
@onready var music_volume_label = $MainMenu/Root/SettingsPanel/MarginContainer/VBoxContainer/MusicLabel
@onready var music_volume_slider = $MainMenu/Root/SettingsPanel/MarginContainer/VBoxContainer/MusicVolumeSlider
@onready var settings_back_button = $MainMenu/Root/SettingsPanel/MarginContainer/VBoxContainer/BackButton
@onready var background_music = $BackgroundMusic

#endregion

#region Lifecycle


func _ready():
	load_ranking()
	load_settings()
	start_button.pressed.connect(_on_start_button_pressed)
	settings_button.pressed.connect(_on_settings_button_pressed)
	exit_button.pressed.connect(_on_exit_button_pressed)
	music_volume_slider.value_changed.connect(_on_music_volume_changed)
	settings_back_button.pressed.connect(_on_settings_back_button_pressed)
	turret_button.pressed.connect(_on_turret_button_pressed)
	damage_upgrade_button.pressed.connect(_on_damage_upgrade_button_pressed)
	speed_upgrade_button.pressed.connect(_on_speed_upgrade_button_pressed)
	sell_tower_button.pressed.connect(_on_sell_tower_button_pressed)
	start_wave_button.pressed.connect(_on_start_wave_button_pressed)
	restart_button.pressed.connect(_on_restart_button_pressed)
	bonus_button.pressed.connect(_on_bonus_button_pressed)
	next_level_button.pressed.connect(_on_next_level_button_pressed)
	secret_level_button.pressed.connect(_on_secret_level_button_pressed)
	secret_sgb_button.pressed.connect(_on_secret_sgb_button_pressed)
	end_exit_button.pressed.connect(_on_exit_button_pressed)
	show_main_menu()


func _process(delta):
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()

	if game_finished:
		return

	if secret_level_active and survival_timer_running:
		survival_time += delta
		survival_time_label.text = "Survival: %s" % format_survival_time(survival_time)
		update_secret_zombie_stat_boost()

	if wave_active and spawner.is_wave_finished() and zombies.get_child_count() == 0:
		end_wave()

#endregion

#region Menu and settings


func show_main_menu():
	get_tree().paused = false
	main_menu.visible = true
	main_menu_buttons.visible = true
	settings_panel.visible = false
	end_screen.visible = false
	set_gameplay_active(false)


func _on_settings_button_pressed():
	main_menu_buttons.visible = false
	settings_panel.visible = true


func _on_settings_back_button_pressed():
	settings_panel.visible = false
	main_menu_buttons.visible = true


func _on_music_volume_changed(value: float):
	set_music_volume(value)
	save_settings()


func set_music_volume(value: float):
	var volume_percent = clampf(value, 0.0, 100.0)
	music_volume_slider.value = volume_percent
	music_volume_label.text = "Music Volume: %d%%" % roundi(volume_percent)
	background_music.volume_db = linear_to_db(volume_percent / 100.0) if volume_percent > 0.0 else -80.0


func load_settings():
	var volume := float(SaveService.load_config_value(
		SETTINGS_SAVE_PATH,
		"audio",
		"music_volume",
		60.0
	))
	set_music_volume(volume)


func save_settings():
	SaveService.save_config_value(
		SETTINGS_SAVE_PATH,
		"audio",
		"music_volume",
		music_volume_slider.value
	)

#endregion

#region Game setup and navigation


func set_gameplay_active(active):
	board.visible = active
	towers.visible = active
	zombies.visible = active
	projectiles.visible = active
	game_ui.visible = active
	end_screen.visible = false
	spawner.set_process(active)
	board.set_process_input(active)
	set_gameplay_processing(active)


func _on_start_button_pressed():
	current_level = 0
	secret_symbol_found = false
	secret_level_active = false
	new_game_button_mode = false
	reset_game()
	main_menu.visible = false
	set_gameplay_active(true)
	update_ui()


func _on_exit_button_pressed():
	get_tree().quit()


func _on_restart_button_pressed():
	if new_game_button_mode:
		_on_start_button_pressed()
		return

	reset_game()
	set_gameplay_active(true)
	update_ui()


func reset_game(preserve_score := false):
	clear_gameplay_nodes()
	base_hp = STARTING_BASE_HP
	gold = STARTING_GOLD
	current_wave = 0
	wave_active = false
	selected_shop_item = ""

	if not preserve_score:
		score = 0

	game_finished = false
	bonus_round_active = false
	bonus_round_preparing = false
	survival_time = 0.0
	survival_timer_running = false
	secret_stat_boost_steps = 0
	secret_build_phase = false
	secret_zombies_defeated = 0
	selected_tower = null
	spawner.reset_spawner()
	apply_current_map()
	status_label.text = "Buy turrets, then start Wave 1"


func apply_current_map():
	current_level = clampi(current_level, 0, MAP_TEXTURES.size() - 1)
	map_background.texture = MAP_TEXTURES[current_level]
	map_background.scale = MAP_SCALES[current_level]
	map_background.position = MAP_POSITIONS[current_level]
	board.configure_for_level(current_level)
	secret_sgb_button.visible = false
	survival_time_label.visible = secret_level_active


func show_status(message: String):
	status_label.text = message


func clear_gameplay_nodes():
	for container in [towers, zombies, projectiles]:
		for child in container.get_children():
			child.queue_free()

	board.occupied_cells.clear()
	board.selected_cell = Vector2i(-1, -1)
	board.queue_redraw()

#endregion

#region Waves and levels


func _on_turret_button_pressed():
	selected_shop_item = "turret"
	selected_tower = null
	status_label.text = "Turret selected. Click a free tile to place it."
	update_ui()


func _on_start_wave_button_pressed():
	if secret_build_phase:
		resume_secret_survival()
		return

	if wave_active:
		return

	if bonus_round_preparing:
		start_bonus_round()
		return

	if not secret_level_active and current_wave >= MAX_WAVES:
		return

	if secret_level_active:
		current_wave = 1
		wave_active = true
		survival_timer_running = true
		selected_shop_item = ""
		selected_tower = null
		spawner.start_continuous(get_spawn_rate())
		status_label.text = "Survival started. Zombies will spawn continuously."
		update_ui()
		return

	current_wave += 1
	wave_active = true
	selected_shop_item = ""
	selected_tower = null
	var zombie_count = FIRST_WAVE_ZOMBIES + (current_wave - 1) * ZOMBIES_PER_WAVE_INCREASE
	spawner.start_wave(zombie_count, get_spawn_rate())
	status_label.text = "Wave %d started: %d zombies" % [current_wave, zombie_count]
	update_ui()


func _on_bonus_button_pressed():
	game_finished = false
	bonus_round_preparing = true
	bonus_round_active = false
	wave_active = false
	end_screen.visible = false
	game_ui.visible = true
	set_gameplay_processing(true)
	spawner.set_process(false)
	board.set_process_input(true)
	secret_sgb_button.visible = false
	status_label.text = "Prepare for the bonus round. Build and upgrade, then press Start Wave."
	update_ui()


func _on_next_level_button_pressed():
	if not has_next_level():
		return

	current_level += 1
	reset_game(true)
	end_screen.visible = false
	set_gameplay_active(true)
	status_label.text = "Map %d unlocked. Prepare your defenses." % (current_level + 1)
	update_ui()


func has_next_level() -> bool:
	return current_level + 1 < STANDARD_LEVEL_COUNT


func _on_secret_sgb_button_pressed():
	secret_symbol_found = true
	secret_sgb_button.text = "SGD FOUND"
	secret_sgb_button.disabled = true
	status_label.text = "Secret found: SGD. Win the bonus round to unlock its level."


func _on_secret_level_button_pressed():
	current_level = SECRET_LEVEL_INDEX
	secret_level_active = true
	survival_time = 0.0
	survival_timer_running = false
	reset_game(true)
	gold = SECRET_STARTING_GOLD
	end_screen.visible = false
	set_gameplay_active(true)
	status_label.text = "Secret survival level. Build defenses, then start continuous survival."
	update_ui()


func start_bonus_round():
	bonus_round_preparing = false
	bonus_round_active = true
	wave_active = true
	selected_shop_item = ""
	selected_tower = null
	spawner.set_process(true)
	board.set_process_input(false)
	secret_sgb_button.visible = current_level == 1 and not secret_symbol_found
	secret_sgb_button.disabled = false
	secret_sgb_button.text = "SGD"
	spawner.start_wave(BONUS_ROUND_ZOMBIES, get_spawn_rate())
	status_label.text = "Bonus round started: %d zombies" % BONUS_ROUND_ZOMBIES
	update_ui()


func end_wave():
	wave_active = false

	if bonus_round_active:
		bonus_round_active = false
		show_end_screen("Victory", true)
	elif current_wave >= MAX_WAVES:
		show_end_screen("Victory")
	else:
		status_label.text = "Wave %d cleared. Prepare for the next wave." % current_wave

	update_ui()


func show_end_screen(title, bonus_cleared := false):
	wave_active = false
	game_finished = true
	save_score_to_ranking()
	best_score = max(best_score, score)
	end_label.text = title
	end_score_label.text = "Score: %d   Best: %d" % [score, best_score]
	ranking_label.text = get_ranking_text()
	var won = title == "Victory"
	new_game_button_mode = false
	restart_button.text = "Restart"
	restart_button.visible = not won
	bonus_button.visible = won and not bonus_cleared
	next_level_button.visible = won and has_next_level()
	secret_level_button.visible = won and current_level == 1 and secret_symbol_found

	if won and not has_next_level() and current_level < STANDARD_LEVEL_COUNT:
		end_label.text = "Campaign Complete"

	if won and bonus_cleared and current_level == 1:
		new_game_button_mode = true
		restart_button.text = "New Game"
		restart_button.visible = true

		if secret_symbol_found:
			end_label.text = "Secret Level Unlocked"
		else:
			end_label.text = "Game Complete"

	if secret_level_active:
		survival_timer_running = false
		end_label.text = "Secret Run Over"
		end_score_label.text = "Survived: %s   Kills: %d" % [
			format_survival_time(survival_time),
			secret_zombies_defeated
		]
		bonus_button.visible = false
		next_level_button.visible = false
		secret_level_button.visible = false
		new_game_button_mode = true
		restart_button.text = "New Game"
		restart_button.visible = true

	end_screen.visible = true
	game_ui.visible = false
	spawner.set_process(false)
	board.set_process_input(false)
	set_gameplay_processing(false)


func show_defeat_screen():
	show_end_screen("Defeat")

#endregion

#region Secret survival mode


func update_secret_zombie_stat_boost():
	var target_steps = floori(survival_time / SECRET_STAT_BOOST_INTERVAL)

	while secret_stat_boost_steps < target_steps:
		secret_stat_boost_steps += 1
		boost_active_secret_zombies()
		spawner.spawn_rate = max(
			SECRET_MIN_SPAWN_RATE,
			spawner.spawn_rate / SECRET_STAT_BOOST_MULTIPLIER
		)
		start_secret_build_phase()


func start_secret_build_phase():
	secret_build_phase = true
	wave_active = false
	survival_timer_running = false
	spawner.set_process(false)
	set_gameplay_processing(false)
	board.set_process_input(true)
	selected_shop_item = ""
	selected_tower = null
	status_label.text = "Upgrade phase. Enemies +%d%% stats and spawn speed. Build, then Resume." % SECRET_STAT_BOOST_PERCENT
	update_ui()


func resume_secret_survival():
	secret_build_phase = false
	wave_active = true
	survival_timer_running = true
	spawner.set_process(true)
	set_gameplay_processing(true)
	board.set_process_input(true)
	status_label.text = "Survival resumed. Enemy boost: +%d%%." % (
		secret_stat_boost_steps * SECRET_STAT_BOOST_PERCENT
	)
	update_ui()


func boost_active_secret_zombies():
	for zombie in zombies.get_children():
		if not is_instance_valid(zombie):
			continue

		zombie.speed *= SECRET_STAT_BOOST_MULTIPLIER
		zombie.max_hp = maxi(1, roundi(zombie.max_hp * SECRET_STAT_BOOST_MULTIPLIER))
		zombie.hp = maxi(1, roundi(zombie.hp * SECRET_STAT_BOOST_MULTIPLIER))

		if zombie.has_method("update_health_bar"):
			zombie.update_health_bar()


func get_secret_stat_multiplier() -> float:
	if not secret_level_active:
		return 1.0

	return pow(SECRET_STAT_BOOST_MULTIPLIER, secret_stat_boost_steps)


func format_survival_time(total_seconds: float) -> String:
	var seconds = floori(total_seconds)
	var minutes = floori(seconds / 60.0)
	return "%02d:%02d" % [minutes, seconds % 60]

#endregion

#region Tower management


func set_gameplay_processing(active):
	for container in [towers, zombies, projectiles]:
		for child in container.get_children():
			child.set_process(active)
			child.set_physics_process(active)


func try_buy_tower() -> bool:
	if wave_active and not can_modify_secret_defenses():
		status_label.text = "You can only build between waves."
		return false

	if selected_shop_item != "turret":
		status_label.text = "Select a turret in the shop first."
		return false

	if gold < TOWER_COST:
		status_label.text = "Not enough gold."
		return false

	gold -= TOWER_COST
	selected_tower = null
	status_label.text = "Turret placed."
	update_ui()
	return true


func select_tower(tower):
	if tower == null or not is_instance_valid(tower):
		selected_tower = null
		update_ui()
		return

	if wave_active and not can_modify_secret_defenses():
		status_label.text = "You can upgrade towers between waves."
		return

	selected_shop_item = ""
	selected_tower = tower
	status_label.text = "Tower selected. Upgrade damage or attack speed."
	update_ui()


func _on_damage_upgrade_button_pressed():
	if selected_tower == null or not is_instance_valid(selected_tower):
		status_label.text = "Select a tower first."
		selected_tower = null
		update_ui()
		return

	if wave_active and not can_modify_secret_defenses():
		status_label.text = "You can upgrade towers between waves."
		return

	if not selected_tower.can_upgrade_damage():
		status_label.text = "Damage is already maxed."
		update_ui()
		return

	var cost = selected_tower.get_damage_upgrade_cost()

	if gold < cost:
		status_label.text = "Not enough gold."
		update_ui()
		return

	gold -= cost
	selected_tower.upgrade_damage()
	status_label.text = "Tower damage upgraded."
	update_ui()


func _on_speed_upgrade_button_pressed():
	if selected_tower == null or not is_instance_valid(selected_tower):
		status_label.text = "Select a tower first."
		selected_tower = null
		update_ui()
		return

	if wave_active and not can_modify_secret_defenses():
		status_label.text = "You can upgrade towers between waves."
		return

	if not selected_tower.can_upgrade_speed():
		status_label.text = "Attack speed is already maxed."
		update_ui()
		return

	var cost = selected_tower.get_speed_upgrade_cost()

	if gold < cost:
		status_label.text = "Not enough gold."
		update_ui()
		return

	gold -= cost
	selected_tower.upgrade_speed()
	status_label.text = "Tower attack speed upgraded."
	update_ui()


func _on_sell_tower_button_pressed():
	if selected_tower == null or not is_instance_valid(selected_tower):
		status_label.text = "Select a tower first."
		selected_tower = null
		update_ui()
		return

	if wave_active and not can_modify_secret_defenses():
		status_label.text = "You can sell towers between waves."
		return

	var tower_to_sell = selected_tower
	selected_tower = null
	gold += TOWER_SELL_REFUND

	if tower_to_sell.board != null:
		tower_to_sell.board.remove_tower_at(tower_to_sell.grid_cell)

	tower_to_sell.queue_free()
	status_label.text = "Tower sold for %d gold." % TOWER_SELL_REFUND
	update_ui()


func can_modify_secret_defenses() -> bool:
	return secret_level_active and secret_build_phase

#endregion

#region Economy and enemy scaling


func add_gold(amount):
	gold += amount
	score += amount
	print("Gold:", gold)
	update_ui()


func register_zombie_defeated():
	if not secret_level_active:
		return

	secret_zombies_defeated += 1
	update_ui()


func get_basic_zombie_reward() -> int:
	return BASIC_ZOMBIE_REWARD


func get_titan_zombie_reward() -> int:
	return TITAN_ZOMBIE_REWARD


func get_flying_zombie_reward() -> int:
	return FLYING_ZOMBIE_REWARD


func get_zombie_speed() -> float:
	var speed = BASE_ZOMBIE_SPEED + max(current_wave - 1, 0) * ZOMBIE_SPEED_INCREASE_PER_WAVE
	return speed * get_secret_stat_multiplier()


func get_zombie_hp() -> int:
	var wave = max(current_wave, 1)

	if wave <= 4:
		return roundi(
			(BASE_ZOMBIE_HP + (wave - 1) * BASIC_ZOMBIE_HP_INCREASE_EARLY)
			* get_secret_stat_multiplier()
		)

	return roundi((
		BASE_ZOMBIE_HP
		+ 3 * BASIC_ZOMBIE_HP_INCREASE_EARLY
		+ (wave - 4) * BASIC_ZOMBIE_HP_INCREASE_LATE
	) * get_secret_stat_multiplier())


func get_titan_zombie_speed() -> float:
	var speed = TITAN_STARTING_SPEED + max(current_wave - 5, 0) * TITAN_SPEED_INCREASE_PER_WAVE

	if bonus_round_active:
		speed *= BONUS_TITAN_STAT_MULTIPLIER

	return speed * get_secret_stat_multiplier()


func get_titan_zombie_hp() -> int:
	var hp = TITAN_STARTING_HP + max(current_wave - 5, 0) * TITAN_HP_INCREASE_PER_WAVE

	if bonus_round_active:
		hp = roundi(hp * BONUS_TITAN_STAT_MULTIPLIER)

	return roundi(hp * get_secret_stat_multiplier())


func get_flying_zombie_speed() -> float:
	return (
		FLYING_ZOMBIE_BASE_SPEED
		+ max(current_wave - 1, 0) * FLYING_ZOMBIE_SPEED_INCREASE_PER_WAVE
	) * get_secret_stat_multiplier()


func get_flying_zombie_hp() -> int:
	return roundi((
		FLYING_ZOMBIE_BASE_HP
		+ max(current_wave - 1, 0) * FLYING_ZOMBIE_HP_INCREASE_PER_WAVE
	) * get_secret_stat_multiplier())


func get_spawn_rate() -> float:
	var spawn_rate = max(
		MIN_SPAWN_RATE,
		BASE_SPAWN_RATE - max(current_wave - 1, 0) * SPAWN_RATE_DECREASE_PER_WAVE
	)

	if secret_level_active:
		spawn_rate /= pow(SECRET_STAT_BOOST_MULTIPLIER, secret_stat_boost_steps)
		return max(SECRET_MIN_SPAWN_RATE, spawn_rate)

	return spawn_rate

#endregion

#region User interface and base health


func update_ui():
	if selected_tower != null and not is_instance_valid(selected_tower):
		selected_tower = null

	gold_label.text = "Gold: %d" % gold
	score_label.text = "Score: %d" % score
	wave_label.text = "Kills: %d" % secret_zombies_defeated if secret_level_active else "Wave: %d/%d" % [current_wave, MAX_WAVES]
	level_label.text = "Secret Map" if secret_level_active else "Map: %d/%d" % [current_level + 1, STANDARD_LEVEL_COUNT]
	base_label.text = "Base HP: %d" % base_hp
	turret_button.text = "%d Gold" % TOWER_COST
	turret_button.disabled = (wave_active and not can_modify_secret_defenses()) or gold < TOWER_COST
	update_tower_upgrade_ui()
	if secret_build_phase:
		start_wave_button.text = "Resume"
	elif secret_level_active:
		start_wave_button.text = "Start Survival"
	else:
		start_wave_button.text = "Start Bonus" if bonus_round_preparing else "Start Wave"
	start_wave_button.disabled = (
		wave_active
		or (not secret_level_active and current_wave >= MAX_WAVES and not bonus_round_preparing)
	)


func damage_base(amount):
	if game_finished:
		return

	base_hp -= amount
	print("Base HP:", base_hp)
	update_ui()

	if base_hp <= 0:
		print("GAME OVER")
		status_label.text = "Game Over"
		show_defeat_screen()


func update_tower_upgrade_ui():
	var has_tower = selected_tower != null and is_instance_valid(selected_tower)

	if not has_tower:
		tower_info_label.text = "No tower"
		damage_upgrade_button.text = "DMG"
		speed_upgrade_button.text = "SPD"
		sell_tower_button.text = "Sell"
		damage_upgrade_button.disabled = true
		speed_upgrade_button.disabled = true
		sell_tower_button.disabled = true
		return

	tower_info_label.text = "Upg D%d S%d" % [selected_tower.damage_level, selected_tower.speed_level]

	var damage_cost = selected_tower.get_damage_upgrade_cost()
	var speed_cost = selected_tower.get_speed_upgrade_cost()

	damage_upgrade_button.text = "DMG %d" % damage_cost if selected_tower.can_upgrade_damage() else "DMG MAX"
	speed_upgrade_button.text = "SPD %d" % speed_cost if selected_tower.can_upgrade_speed() else "SPD MAX"
	sell_tower_button.text = "Sell %d" % TOWER_SELL_REFUND
	var defenses_locked = wave_active and not can_modify_secret_defenses()
	damage_upgrade_button.disabled = defenses_locked or not selected_tower.can_upgrade_damage() or gold < damage_cost
	speed_upgrade_button.disabled = defenses_locked or not selected_tower.can_upgrade_speed() or gold < speed_cost
	sell_tower_button.disabled = defenses_locked

#endregion

#region Ranking persistence


func save_score_to_ranking():
	ranking_scores.append(score)
	ranking_scores.sort()
	ranking_scores.reverse()

	if ranking_scores.size() > MAX_RANKING_ENTRIES:
		ranking_scores.resize(MAX_RANKING_ENTRIES)

	if not ranking_scores.is_empty():
		best_score = ranking_scores[0]

	save_ranking()


func get_ranking_text() -> String:
	if ranking_scores.is_empty():
		return "Ranking\nNo scores yet"

	var text = "Ranking"

	for index in range(ranking_scores.size()):
		text += "\n%d. %d" % [index + 1, ranking_scores[index]]

	return text


func save_ranking():
	SaveService.save_integer_list(RANKING_SAVE_PATH, ranking_scores)


func load_ranking():
	ranking_scores = SaveService.load_integer_list(
		RANKING_SAVE_PATH,
		MAX_RANKING_ENTRIES
	)

	if not ranking_scores.is_empty():
		best_score = ranking_scores[0]

#endregion
