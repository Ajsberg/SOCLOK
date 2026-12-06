extends Node

## Segmenty Visual Novel grane po pierwszym poziomie TD (między TD1 i TD2).
const TIMELINES: Array[String] = ["S5", "S6", "S7"]
const NEXT_SCENE := "res://Scenes/Game/Game2.tscn"

var _index := 0

func _ready() -> void:
	Dialogic.timeline_ended.connect(_on_timeline_ended)
	_start_next()

func _start_next() -> void:
	if _index >= TIMELINES.size():
		_index = 0
		get_tree().change_scene_to_file(NEXT_SCENE)
		return
	Dialogic.start(TIMELINES[_index])
	_index += 1

func _on_timeline_ended() -> void:
	_start_next.call_deferred()
