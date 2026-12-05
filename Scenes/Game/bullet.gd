extends Area2D

var speed := 400.0
var direction := Vector2.RIGHT
var life := 2.0
var damage := 25

# Called when the node enters the scene tree for the first time.
func setup(dir: Vector2) -> void:
	direction = dir.normalized()
	rotation = direction.angle()


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	global_position += direction * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("Enemies"):
		return
	var enemy := body.get_parent() as BasicEnemy
	if enemy != null:
		enemy.take_damage(damage)
	queue_free()
