extends Control
## Main menu controller.
##
## Attach this script to the root node "MainMenu" of res://Scenes/Menu/MainMenu.tscn
## (drag this file onto that node in the Scene dock).
##
## The three buttons are marked "Access as Unique Name" in the editor, which is
## why %ButtonPlay works here without spelling out the full node path
## (BackgroundColour/CenterContainer/MenuBox/ButtonPlay).

## Scene paths must be exact res:// paths that include the .tscn extension.
const GAME_SCENE := "res://Scenes/Game/Game.tscn"
const SETTINGS_SCENE := "res://Scenes/Menu/SettingsMenu.tscn"
const VN_SCENE := "res://Scenes/Story/Story1.tscn"
const CREDITS_SCENE := "res://Scenes/Menu/Credits.tscn"


func _ready() -> void:
	# A Button does nothing on its own: it only *emits* the "pressed" signal.
	# Connecting that signal to a method makes the method run when it is emitted.
	%ButtonPlay.pressed.connect(_on_button_play_pressed)
	%ButtonSettings.pressed.connect(_on_button_settings_pressed)
	%ButtonQuit.pressed.connect(_on_button_quit_pressed)
	%ButtonCredits.pressed.connect(_on_button_credits_pressed)


func _on_button_play_pressed() -> void:
	%ButtonPlay.disabled = true      # blokada podwójnego kliknięcia
	_change_scene(VN_SCENE)


func _on_button_settings_pressed() -> void:
	_change_scene(SETTINGS_SCENE)


func _on_button_credits_pressed() -> void:
	_change_scene(CREDITS_SCENE)


func _on_button_quit_pressed() -> void:
	# Stops the running game. When testing from the editor, only the running
	# project window closes; the editor itself stays open.
	get_tree().quit()


## Swaps the current scene for another one. Godot frees the old scene by itself,
## so never call queue_free() on it manually here.
func _change_scene(path: String) -> void:
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("Could not open %s (error %d)" % [path, error])
