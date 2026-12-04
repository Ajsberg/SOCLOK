extends PathFollow2D

const EnemyScene := preload("res://Scenes/Game/basic_enemy.tscn")

# Called when the node enters the scene tree for the first time.

# Called every frame. 'delta' is the elapsed time since the previous frame.


func _on_timer_timeout() -> void:
	var path := get_parent() as Path2D
	var enemy := EnemyScene.instantiate()
	path.add_child(enemy)
