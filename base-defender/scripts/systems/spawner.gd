extends Node2D

#region Resources and wave state

var zombie_scene = preload("res://scenes/zombies/basic_zombie.tscn")
var titan_zombie_scene = preload("res://scenes/zombies/titan_zombie.tscn")
var flying_zombie_scene = preload("res://scenes/zombies/flying_zombie.tscn")

var spawn_timer = 0.0
var spawn_rate = 0.7
var zombies_left_to_spawn = 0
var wave_active = false
var spawned_this_wave = 0
var titan_spawned_this_wave = 0
var zombies_total_this_wave = 0
var continuous_mode = false

#endregion

#region Wave control


func _process(delta):
	if not wave_active:
		return

	spawn_timer -= delta

	if spawn_timer <= 0 and (continuous_mode or zombies_left_to_spawn > 0):
		spawn_zombie()

		if not continuous_mode:
			zombies_left_to_spawn -= 1

		spawn_timer = spawn_rate

	if not continuous_mode and zombies_left_to_spawn <= 0:
		wave_active = false


func start_wave(zombie_count, wave_spawn_rate):
	continuous_mode = false
	zombies_left_to_spawn = zombie_count
	zombies_total_this_wave = zombie_count
	spawn_rate = wave_spawn_rate
	spawn_timer = 0.0
	spawned_this_wave = 0
	titan_spawned_this_wave = 0
	wave_active = true


func start_continuous(wave_spawn_rate):
	continuous_mode = true
	zombies_left_to_spawn = 0
	zombies_total_this_wave = 0
	spawn_rate = wave_spawn_rate
	spawn_timer = 0.0
	spawned_this_wave = 0
	titan_spawned_this_wave = 0
	wave_active = true


func reset_spawner():
	continuous_mode = false
	zombies_left_to_spawn = 0
	zombies_total_this_wave = 0
	spawn_timer = 0.0
	wave_active = false
	spawned_this_wave = 0
	titan_spawned_this_wave = 0


func is_wave_finished() -> bool:
	return not continuous_mode and not wave_active and zombies_left_to_spawn <= 0

#endregion

#region Spawning


func spawn_zombie():
	var board = get_parent().get_node("Board")
	var main = get_tree().current_scene
	var is_titan = should_spawn_titan(main)
	var is_flying = not is_titan and should_spawn_flying(main)

	var zombie

	if is_titan:
		zombie = titan_zombie_scene.instantiate()
	elif is_flying:
		zombie = flying_zombie_scene.instantiate()
	else:
		zombie = zombie_scene.instantiate()

	spawned_this_wave += 1

	if is_titan:
		titan_spawned_this_wave += 1

	get_parent().get_node("Zombies").add_child(zombie)

	zombie.global_position = board.cell_to_world(board.spawn_cell)
	zombie.scale = Vector2(0.6, 0.6) if is_titan else Vector2(0.4, 0.4)

	if is_titan:
		zombie.speed = main.get_titan_zombie_speed()
		zombie.set_max_hp(main.get_titan_zombie_hp())
		zombie.reward = main.get_titan_zombie_reward()
	elif is_flying:
		zombie.speed = main.get_flying_zombie_speed()
		zombie.set_max_hp(main.get_flying_zombie_hp())
		zombie.reward = main.get_flying_zombie_reward()
	else:
		zombie.speed = main.get_zombie_speed()
		zombie.set_max_hp(main.get_zombie_hp())
		zombie.reward = main.get_basic_zombie_reward()

	zombie.base_damage = 3 if is_titan else 1

	if not is_flying:
		zombie.attack_damage = zombie.base_damage
		zombie.crushes_towers = is_titan

	if zombie.has_method("recalculate_path"):
		zombie.recalculate_path()


func should_spawn_flying(main) -> bool:
	if main == null:
		return false

	if main.bonus_round_active:
		return spawned_this_wave % 3 == 1

	return spawned_this_wave % 4 == 2


func should_spawn_titan(main) -> bool:
	if main == null:
		return false

	if main.secret_level_active:
		return main.survival_time >= 60.0 and spawned_this_wave % 8 == 7

	if main.bonus_round_active:
		return is_bonus_titan_spawn(spawned_this_wave)

	if main.current_wave < 4:
		return false

	if main.current_wave == 4:
		return spawned_this_wave < 4

	if main.current_wave == 5:
		return spawned_this_wave < 7

	return false


func is_bonus_titan_spawn(spawn_index: int) -> bool:
	var position = spawn_index
	var titan_group_size = 4

	while titan_group_size <= 12:
		if position < 10:
			return false

		position -= 10

		if position < titan_group_size:
			return true

		position -= titan_group_size
		titan_group_size += 1

	return false

#endregion
