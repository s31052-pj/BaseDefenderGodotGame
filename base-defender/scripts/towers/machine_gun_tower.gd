extends Node2D

var bullet_scene = preload("res://scenes/projectiles/bullet.tscn")

var fire_rate = 0.5
var fire_timer = 0.0
var bullet_damage = 1
var damage_level = 0
var speed_level = 0
var max_upgrade_level = 3
var base_upgrade_cost = 10
var upgrade_cost_increase = 5

var attack_range = 300.0

var hp = 5
var grid_cell = Vector2i(-1, -1)
var board = null


func _process(delta):
	fire_timer -= delta
	var target = get_target_in_range()

	if fire_timer <= 0 and target != null:
		shoot(target)
		fire_timer = fire_rate


func get_target_in_range():
	var zombies = get_tree().current_scene.get_node("Zombies").get_children()
	var closest_zombie = null
	var closest_distance = attack_range

	for zombie in zombies:
		if not is_instance_valid(zombie):
			continue

		var distance = global_position.distance_to(zombie.global_position)

		if distance <= closest_distance:
			closest_distance = distance
			closest_zombie = zombie

	return closest_zombie


func shoot(target):
	var bullet = bullet_scene.instantiate()
	bullet.global_position = global_position
	bullet.target = target
	bullet.damage = bullet_damage

	get_tree().current_scene.get_node("Projectiles").add_child(bullet)


func take_damage(amount):
	hp -= amount
	print("Tower HP:", hp)

	if hp <= 0:
		if board != null:
			board.remove_tower_at(grid_cell)

		queue_free()


func get_damage_upgrade_cost() -> int:
	return base_upgrade_cost + min(damage_level, max_upgrade_level - 1) * upgrade_cost_increase


func get_speed_upgrade_cost() -> int:
	return base_upgrade_cost + min(speed_level, max_upgrade_level - 1) * upgrade_cost_increase


func can_upgrade_damage() -> bool:
	return damage_level < max_upgrade_level


func can_upgrade_speed() -> bool:
	return speed_level < max_upgrade_level


func upgrade_damage():
	if not can_upgrade_damage():
		return

	damage_level += 1
	bullet_damage += 1


func upgrade_speed():
	if not can_upgrade_speed():
		return

	speed_level += 1
	fire_rate = max(0.2, fire_rate - 0.1)
