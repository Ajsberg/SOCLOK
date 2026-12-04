extends PathFollow2D

const EnemyScene := preload("res://Scenes/Game/basic_enemy.tscn")

func _on_mob_timer_timeout() -> void:
	var path := get_parent() as Path2D
	var enemy := EnemyScene.instantiate()
	path.add_child(enemy)
	print("spawn; dzieci Path2D: ", path.get_child_count())
