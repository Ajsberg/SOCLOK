extends PathFollow2D

const EnemyScene := preload("res://Scenes/Game/basic_enemy.tscn")
@onready var mob_timer: Timer = $"../../MobTimer"
@onready var start_timer: Timer = $"../../StartTimer"
@onready var board := get_node("../..") as BasicTD



func _process(delta: float) -> void:
	if start_timer.time_left != 0:
		var TimeLeft = start_timer.time_left
		var TimeLeftInt = int(TimeLeft)
		print(TimeLeftInt)

func _on_start_timer_timeout() -> void:
	print("START!")
	mob_timer.start()

func _on_mob_timer_timeout() -> void:
	var path := get_parent() as Path2D
	var enemy := EnemyScene.instantiate()
	enemy.board = board
	path.add_child(enemy)
	var b := board.pick_branch()
	if b != null:
		enemy.use_branch(b)
	print("spawn; dzieci Path2D: ", path.get_child_count())
