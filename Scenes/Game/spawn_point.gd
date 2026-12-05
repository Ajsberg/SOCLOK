extends PathFollow2D

const EnemyScene := preload("res://Scenes/Game/basic_enemy.tscn")

@export var waves: Array[int] = [4, 6, 9, 12, 16]
@export var wave_gap := 1.5

@onready var mob_timer: Timer = $"../../MobTimer"
@onready var start_timer: Timer = $"../../StartTimer"
@onready var board := get_node("../..") as BasicTD

var wave_index := 0
var to_spawn := 0
var wave_running := false

func _on_start_timer_timeout() -> void:
	start_wave(0)

func start_wave(i: int) -> void:
	if i >= waves.size():
		return
	wave_index = i
	to_spawn = waves[i]
	wave_running = true
	board.game.set_wave(i + 1, waves.size())
	mob_timer.start()

func _on_mob_timer_timeout() -> void:
	if to_spawn <= 0:
		mob_timer.stop()
		return
	_spawn_one()
	to_spawn -= 1
	if to_spawn <= 0:
		mob_timer.stop()

func _spawn_one() -> void:
	var path := get_parent() as Path2D
	var enemy := EnemyScene.instantiate()
	enemy.board = board
	path.add_child(enemy)
	var b := board.pick_branch()
	if b != null:
		enemy.use_branch(b)

func _process(_delta: float) -> void:
	if not wave_running or to_spawn > 0:
		return
	if get_tree().get_nodes_in_group("Enemies").is_empty():
		wave_running = false
		_finish_wave()

func _finish_wave() -> void:
	if wave_index + 1 >= waves.size():
		board.complete_level()
		return
	get_tree().create_timer(wave_gap, false).timeout.connect(
		start_wave.bind(wave_index + 1))
