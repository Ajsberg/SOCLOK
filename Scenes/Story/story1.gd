extends Node

const GAME_SCENE := "res://Scenes/Game/Game.tscn"

func _ready() -> void:
	Dialogic.timeline_ended.connect(_on_timeline_ended)
	Dialogic.start("S1")

func _on_timeline_ended() -> void:
	get_tree().change_scene_to_file(GAME_SCENE)
