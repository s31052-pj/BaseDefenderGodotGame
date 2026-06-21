extends CharacterBody2D

var speed = 135.0
var max_hp = 8
var hp = 8
var reward = 15
var base_damage = 1

var board = null
var target_position = Vector2.ZERO

@onready var health_bar = $HealthBar


func _ready():
	board = get_tree().current_scene.get_node("Board")
	target_position = board.cell_to_world(board.base_cell)
	update_health_bar()


func _physics_process(delta):
	global_position = global_position.move_toward(target_position, speed * delta)

	if global_position.distance_to(target_position) < 3.0:
		reach_base()


func reach_base():
	var main = get_tree().current_scene

	if main.has_method("damage_base"):
		main.damage_base(base_damage)

	queue_free()


func take_damage(amount):
	hp -= amount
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
