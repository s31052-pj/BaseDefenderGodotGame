extends CharacterBody2D

var speed = 100.0
var max_hp = 10
var hp = 10
var reward = 5
var base_damage = 1
var crushes_towers = false

var board = null
var path = []
var path_index = 0

var attack_damage = 1
var attack_rate = 0.8
var attack_timer = 0.0

var target_tower = null
var attacking_tower = false

@onready var health_bar = $HealthBar


func _ready():
	attack_damage = base_damage
	board = get_tree().current_scene.get_node("Board")
	update_health_bar()
	recalculate_path()


func _physics_process(delta):
	attack_timer -= delta

	if attacking_tower:
		handle_tower_attack(delta)
		return

	if path.is_empty():
		recalculate_path()
		return

	if path_index >= path.size():
		reach_base()
		return

	if crushes_towers:
		var next_cell = path[path_index]

		if board.occupied_cells.has(next_cell):
			target_tower = board.occupied_cells[next_cell]
			attacking_tower = true
			handle_tower_attack(delta)
			return

	var target_pos = board.cell_to_world(path[path_index])
	global_position = global_position.move_toward(target_pos, speed * delta)

	if global_position.distance_to(target_pos) < 3:
		path_index += 1

		if path_index >= path.size():
			if target_tower != null and is_instance_valid(target_tower):
				attacking_tower = true
			else:
				reach_base()


func recalculate_path():
	if board == null:
		board = get_tree().current_scene.get_node("Board")

	var current_cell = board.world_to_cell(global_position)

	if crushes_towers:
		path = board.find_path_ignoring_towers(current_cell, board.base_cell)
	else:
		path = board.find_path(current_cell, board.base_cell)

	if not path.is_empty():
		target_tower = null
		attacking_tower = false

		if path.size() > 1:
			path_index = 1
		else:
			path_index = 0

		return

	var attack_data = board.get_blocking_tower_attack_data(current_cell)

	target_tower = attack_data["tower"]
	path = attack_data["path"]

	if target_tower != null and not path.is_empty():
		attacking_tower = false

		if path.size() > 1:
			path_index = 1
		else:
			path_index = 0
	else:
		path = []
		path_index = 0


func handle_tower_attack(delta):
	if target_tower == null or not is_instance_valid(target_tower):
		target_tower = null
		attacking_tower = false
		recalculate_path()
		return

	var tower_pos = target_tower.global_position

	if global_position.distance_to(tower_pos) > 55:
		global_position = global_position.move_toward(tower_pos, speed * delta)
		return

	if attack_timer <= 0:
		target_tower.take_damage(attack_damage)
		attack_timer = attack_rate


func reach_base():
	var main = get_tree().current_scene

	if main.has_method("damage_base"):
		main.damage_base(base_damage)

	queue_free()


func take_damage(amount):
	hp -= amount
	print("Zombie HP:", hp)
	update_health_bar()

	if hp <= 0:
		var main = get_tree().current_scene

		if main.has_method("add_gold"):
			main.add_gold(reward)

		if main.has_method("register_zombie_defeated"):
			main.register_zombie_defeated()

		queue_free()


func set_max_hp(value):
	max_hp = value
	hp = value
	update_health_bar()


func update_health_bar():
	if health_bar == null:
		return

	health_bar.max_value = max_hp
	health_bar.value = max(hp, 0)
