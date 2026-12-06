extends Control

@export var next_scene_path: String = ""

@onready var restart_button: Button = $VBoxContainer/Buttons/Restart
@onready var back_menu_button: Button = $VBoxContainer/Buttons/BackMenu
@onready var title_label: Label = $VBoxContainer/Title

var _continuing := false

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	restart_button.pressed.connect(_on_restart_pressed)
	back_menu_button.pressed.connect(_on_back_menu_pressed)
	var board := _find_board()
	if board != null:
		board.game_over.connect(_on_game_over)
		board.level_completed.connect(_on_level_completed)
	else:
		print("GameOver: brak BasicTD — uruchom Game.tscn")

func _on_game_over() -> void:
	_continuing = false
	title_label.text = "Game Over"
	restart_button.text = "Restart"
	visible = true

func _on_level_completed() -> void:
	_continuing = next_scene_path != ""
	title_label.text = "Level Complete"
	restart_button.text = "Continue" if _continuing else "Restart"
	visible = true

func _on_restart_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	if not _continuing:
		get_tree().reload_current_scene()
		return
	if ResourceLoader.exists(next_scene_path):
		get_tree().change_scene_to_file(next_scene_path)
	else:
		print("GameOver: nie znaleziono scenki '", next_scene_path, "' — restartuję poziom")
		get_tree().reload_current_scene()

func _on_back_menu_pressed() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file("res://Scenes/Menu/MainMenu.tscn")

func _find_board() -> BasicTD:
	var p := get_parent()
	var root := p.get_parent() if p != null else null
	if root == null:
		return null
	for n in root.get_children():
		if n is BasicTD:
			return n
	return null
