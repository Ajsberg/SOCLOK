extends Node

const NEXT_SCENE := "res://Scenes/Game/Game2.tscn"

func _ready() -> void:
	Dialogic.timeline_ended.connect(_on_timeline_ended)
	Dialogic.start("S2")

func _on_timeline_ended() -> void:
	get_tree().change_scene_to_file(NEXT_SCENE)
