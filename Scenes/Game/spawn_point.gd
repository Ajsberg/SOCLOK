extends PathFollow2D

const EnemyScene := preload("res://Scenes/Game/basic_enemy.tscn")

@export var waves: Array[int] = [4, 6, 9, 12, 16, 3]
@export var wave_gap := 1.5
@export var boss_waves: Array[int] = [6]
@export var boss_textures: Array[Texture2D] = []

@onready var mob_timer: Timer = $"../../MobTimer"
@onready var start_timer: Timer = $"../../StartTimer"
@onready var board := get_node("../..") as BasicTD

var wave_index := 0
var to_spawn := 0
var wave_running := false
var next_wave := 0
var _gap_token := 0
var boss_spawned := 0
func _ready() -> void:
	start_timer.wait_time = 3.0
	start_timer.start(3.0)

func _on_start_timer_timeout() -> void:
	request_wave()

func start_wave(i: int) -> void:
	if i >= waves.size():
		return
	wave_index = i
	next_wave = i + 1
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
	var mob := enemy as BasicEnemy
	if (wave_index + 1) in boss_waves:
		var tex: Texture2D = null
		if boss_spawned < boss_textures.size():
			tex = boss_textures[boss_spawned]
		enemy.make_boss(12.0, tex)
		boss_spawned += 1
	elif mob != null:
		mob.health = int(round(float(mob.health) * wave_hp_factor()))
	var b := board.pick_branch()
	if b != null and mob != null and not mob.is_boss:
		mob.use_branch(b)

func wave_hp_factor() -> float:
	var normal: Array[int] = []
	for i in waves.size():
		if not ((i + 1) in boss_waves):
			normal.append(i)
	if normal.size() <= 1:
		return 1.0
	var k := normal.find(wave_index)
	if k < 0:
		return 1.0
	return 1.0 + float(k) / float(normal.size() - 1)

func _process(_delta: float) -> void:
	if not wave_running or to_spawn > 0:
		return
	if get_tree().get_nodes_in_group("Enemies").is_empty():
		wave_running = false
		_finish_wave()

func request_wave() -> void:
	if wave_running or next_wave >= waves.size():
		return
	_gap_token += 1
	start_wave(next_wave)

func _finish_wave() -> void:
	if next_wave >= waves.size():
		board.complete_level()
		return
	_gap_token += 1
	var token := _gap_token
	await get_tree().create_timer(wave_gap, false).timeout
	if token == _gap_token:
		start_wave(next_wave)
