extends Area2D

var speed = 700.0
var damage = 1
var target = null
var max_lifetime = 2.0
var lifetime = 0.0

func _ready():
	body_entered.connect(_on_body_entered)


func _process(delta):
	lifetime += delta

	if lifetime >= max_lifetime:
		queue_free()
		return

	if target == null or not is_instance_valid(target):
		queue_free()
		return

	var direction = global_position.direction_to(target.global_position)
	global_position += direction * speed * delta
	rotation = direction.angle()


func _on_body_entered(body):
	if body.has_method("take_damage"):
		body.take_damage(damage)
		queue_free()
