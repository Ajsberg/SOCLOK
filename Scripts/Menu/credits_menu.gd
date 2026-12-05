extends Control
## Credits screen controller.
##
## Attach this script to the root node "Credits" of res://Scenes/Menu/Credits.tscn.
##
## The screen has nothing to do except be shown and left again: the "Credits"
## button in the main menu opens it, and Esc (the built-in ui_cancel action) goes
## back. It mirrors res://Scripts/Menu/settings_menu.gd, so both menus close the
## same way.

## Scene paths must be exact res:// paths that include the .tscn extension.
const MAIN_MENU_SCENE := "res://Scenes/Menu/MainMenu.tscn"


func _unhandled_input(event: InputEvent) -> void:
	# ui_cancel is a built-in action that already listens to Esc.
	if event.is_action_pressed("ui_cancel"):
		# Stop the event from being handled twice in the same frame.
		get_viewport().set_input_as_handled()
		_back_to_main_menu()


## Swaps this scene for the main menu. Godot frees the old scene by itself, so
## never call queue_free() on it manually here.
func _back_to_main_menu() -> void:
	var error := get_tree().change_scene_to_file(MAIN_MENU_SCENE)
	if error != OK:
		push_error("Could not open %s (error %d)" % [MAIN_MENU_SCENE, error])
